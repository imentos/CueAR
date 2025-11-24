import ARKit
import SceneKit

public final class ARSessionManager: NSObject, ARSessionDelegate {
    public let session = ARSession()
    public var onCueBallAnchorUpdate: ((ARObjectAnchor) -> Void)?
    public var onCueBallAnchorRemoved: (() -> Void)?
    // Optional transform debug callback supplying raw anchor transform components for comparison with rendering.
    public var onCueBallAnchorTransformDebug: ((UUID, simd_float4x4, SIMD3<Float>, simd_quatf) -> Void)?
    private let cueBallName = "CueBall" // placeholder match reference object name later
    // Detection resiliency settings
    public var enablePlaneDetection: Bool = true
    public var enableEnvironmentTexturing: Bool = true
    public var autoRestartIfNoAnchorSeconds: TimeInterval = 12.0
    private var lastAnchorDetectedTime: TimeInterval?
    private var sessionStartTime: TimeInterval = 0

    private var pendingLossItem: DispatchWorkItem?
    private var hasStarted = false
    private var frameCounter = 0

    public func start() {
        if hasStarted {
            print("[ARSessionManager] start() called again; ignoring subsequent invocation.")
            return
        }
        hasStarted = true
        let config = ARWorldTrackingConfiguration()
        if let reference = loadCueBallReferenceObject() {
            config.detectionObjects = [reference]
            print("[ARSessionManager] Configured detectionObjects with cue ball reference.")
            let extent = reference.extent
            print("[ARSessionManager] Reference extent (m): \(String(format: "%.4f", extent.x)) x \(String(format: "%.4f", extent.y)) x \(String(format: "%.4f", extent.z))")
        } else {
            print("[ARSessionManager] Warning: cue ball reference object not loaded; detection disabled.")
        }
        if enablePlaneDetection { config.planeDetection = [.horizontal] } else { config.planeDetection = [] }
        if enableEnvironmentTexturing { config.environmentTexturing = .automatic }
        config.isAutoFocusEnabled = true
        // Scene reconstruction not strictly required; omitted for performance.
        session.delegate = self
        session.run(config, options: [.resetTracking, .removeExistingAnchors])
        print("[ARSessionManager] Session run initiated.")
        sessionStartTime = CACurrentMediaTime()
        lastAnchorDetectedTime = nil
    }

    private func loadCueBallReferenceObject() -> ARReferenceObject? {
        // First attempt: load from AR Resource Group named "CueBall"
        if let groupObjects = ARReferenceObject.referenceObjects(inGroupNamed: "CueBall", bundle: .main), !groupObjects.isEmpty {
            if let first = groupObjects.first { print("[ARSessionManager] Loaded cue ball from resource group: \(first.name ?? "<unnamed>")") }
            return groupObjects.first
        }
        // Fallback: single file CueBall.arobject
        guard let url = Bundle.main.url(forResource: "CueBall", withExtension: "arobject") else {
            print("[ARSessionManager] CueBall.arobject not found in bundle (file or resource group).")
            return nil
        }
        do {
            let data = try Data(contentsOf: url)
            let object = try NSKeyedUnarchiver.unarchivedObject(ofClass: ARReferenceObject.self, from: data)
            if let obj = object {
                print("[ARSessionManager] Loaded cue ball reference object (file): \(obj.name ?? "<unnamed>")")
            } else {
                print("[ARSessionManager] Unarchiving returned nil for CueBall.arobject.")
            }
            return object
        } catch {
            print("[ARSessionManager] Failed to unarchive CueBall.arobject: \(error)")
            return nil
        }
    }

    private func cancelLossGrace() { pendingLossItem?.cancel(); pendingLossItem = nil }
    private func scheduleLossGrace() {
        cancelLossGrace()
        let work = DispatchWorkItem { [weak self] in
            self?.onCueBallAnchorRemoved?()
        }
        pendingLossItem = work
        DispatchQueue.main.asyncAfter(deadline: .now() + AppConfig.lostGraceSeconds, execute: work)
    }

    public func session(_ session: ARSession, didAdd anchors: [ARAnchor]) {
        for a in anchors {
            guard let obj = a as? ARObjectAnchor else { continue }
            cancelLossGrace()
            print("[ARSessionManager] didAdd: ObjectAnchor id=\(obj.identifier) name=\(obj.referenceObject.name ?? "<none>")")
            lastAnchorDetectedTime = CACurrentMediaTime()
            onCueBallAnchorUpdate?(obj)
        }
    }

    public func session(_ session: ARSession, didUpdate anchors: [ARAnchor]) {
        for a in anchors {
            guard let obj = a as? ARObjectAnchor else { continue }
            cancelLossGrace()
            let t = obj.transform
            let translation = SIMD3<Float>(t.columns.3.x, t.columns.3.y, t.columns.3.z)
            let orientation = simd_quatf(t)
            print("[ARSessionManager] didUpdate: id=\(obj.identifier) pos=\(fmtVec(translation)) quat=\(fmtQuat(orientation))")
            lastAnchorDetectedTime = CACurrentMediaTime()
            onCueBallAnchorTransformDebug?(obj.identifier, t, translation, orientation)
            onCueBallAnchorUpdate?(obj)
        }
    }

    public func session(_ session: ARSession, didRemove anchors: [ARAnchor]) {
        // Grace period instead of immediate loss
        print("[ARSessionManager] didRemove: potential loss scheduling")
        scheduleLossGrace()
    }

    public func session(_ session: ARSession, cameraDidChangeTrackingState camera: ARCamera) {
        switch camera.trackingState {
        case .notAvailable:
            print("[ARSessionManager] Tracking state: notAvailable")
        case .limited(let reason):
            print("[ARSessionManager] Tracking limited: \(reason)")
        case .normal:
            print("[ARSessionManager] Tracking normal")
        }
    }

    public func session(_ session: ARSession, didUpdate frame: ARFrame) {
        frameCounter += 1
        // Throttle logs to avoid spam; every 60 frames (~1 sec at 60fps)
        if frameCounter % 60 == 0 {
            let stateDesc: String
            switch frame.camera.trackingState {
            case .notAvailable: stateDesc = "notAvailable"
            case .limited(let reason): stateDesc = "limited(\(reason))"
            case .normal: stateDesc = "normal"
            }
            // Some platform SDK variants may not expose ARPointCloud.count; log availability only.
            let hasPoints = frame.rawFeaturePoints != nil
            print("[ARSessionManager] Frame #\(frameCounter) tracking=\(stateDesc) featurePointsAvailable=\(hasPoints)")
            // Auto-restart if we've never detected the anchor and exceeded timeout.
            if lastAnchorDetectedTime == nil {
                let elapsed = CACurrentMediaTime() - sessionStartTime
                if elapsed > autoRestartIfNoAnchorSeconds {
                    print("[ARSessionManager] No anchor detected after \(String(format: "%.1f", elapsed))s; restarting session for another attempt.")
                    restartSession()
                }
            }
        }
    }

    private func restartSession() {
        let config = ARWorldTrackingConfiguration()
        if let reference = loadCueBallReferenceObject() {
            config.detectionObjects = [reference]
        }
        if enablePlaneDetection { config.planeDetection = [.horizontal] }
        if enableEnvironmentTexturing { config.environmentTexturing = .automatic }
        config.isAutoFocusEnabled = true
        session.run(config, options: [.resetTracking, .removeExistingAnchors])
        sessionStartTime = CACurrentMediaTime()
        lastAnchorDetectedTime = nil
        print("[ARSessionManager] Session restarted.")
    }

    // Public explicit restart invoked by user action (e.g., ball moved to a new location).
    public func forceRestartDetection() {
        print("[ARSessionManager] Force restart requested by user.")
        restartSession()
    }
}

// MARK: - Formatting helpers
private func fmtVec(_ v: SIMD3<Float>) -> String {
    return String(format: "(%.4f, %.4f, %.4f)", v.x, v.y, v.z)
}
private func fmtQuat(_ q: simd_quatf) -> String {
    return String(format: "(x=%.4f, y=%.4f, z=%.4f, w=%.4f)", q.vector.x, q.vector.y, q.vector.z, q.vector.w)
}
