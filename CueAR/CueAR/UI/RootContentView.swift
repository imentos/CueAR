import SwiftUI
import SceneKit
import ARKit

public struct RootContentView: View {
    @StateObject private var controller = TrainerController()
    @State private var arManager = ARSessionManager()
    @State private var markerRenderer = MarkerRenderer()
    @State private var contactPoint = ContactPoint()
    @State private var ballModel = BallModel()
    @State private var stability = AnchorStabilityHeuristic()
    @State private var adjustMode = false
    @State private var debugMode = false
    @State private var lastAnchorTimestamp: TimeInterval = 0
    @State private var frameRateEstimate: Double = 0
    @State private var lastFrameTime: TimeInterval = 0
    @State private var trackingStateText: String = "--"
    @State private var stabilityFrames: Int = 0
    @State private var colorIndex: Int = 0
    private let customColors: [UIColor] = [.systemOrange, .systemPurple, .systemPink, .systemMint, .systemCyan]

    public init() {}

    public var body: some View {
        ZStack {
            switch controller.state {
            case .scanning:
                ScanningView(scene: markerRenderer.sceneRoot(), session: arManager.session)
                    .onAppear { ensureSession() }
            case .locked:
                if adjustMode {
                    AdjustablePracticeView(scene: markerRenderer.sceneRoot(), session: arManager.session, contactPoint: $contactPoint) {
                        adjustMode = false
                    }
                    .onChange(of: contactPoint) { _ in
                        markerRenderer.update(anchorTransform: ballModel.anchorTransform, contactPoint: contactPoint)
                    }
                } else {
                    PracticeView(scene: markerRenderer.sceneRoot(), session: arManager.session) {
                        adjustMode = true
                    }
                }
            case .lost:
                ZStack {
                    PracticeView(scene: markerRenderer.sceneRoot(), session: arManager.session) {}
                        .opacity(0.3)
                    LostOverlayView { controller.attemptReacquire() }
                }
            }
            // Debug toggle & overlay
            VStack {
                HStack {
                    Button(debugMode ? "Hide Debug" : "Show Debug") {
                        debugMode.toggle()
                        markerRenderer.setDebugVisible(debugMode)
                        markerRenderer.setAlignmentDebug(debugMode)
                    }
                    .buttonStyle(.bordered)
                    .tint(debugMode ? .green : .gray)
                    Button("Restart Detection") {
                        // Reset internal models & stability before restarting.
                        stability.reset()
                        stabilityFrames = 0
                        controller.restartScanning()
                        arManager.forceRestartDetection()
                        lastAnchorTimestamp = 0
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(.orange)
                    if debugMode {
                        Button("Cycle Color") {
                            colorIndex = (colorIndex + 1) % customColors.count
                            markerRenderer.setBallColor(customColors[colorIndex])
                        }
                        .buttonStyle(.bordered)
                    }
                    if debugMode { debugPanel }
                }
                Spacer()
            }
            .padding()
        }
        .onAppear { hookCallbacks() }
        .onReceive(NotificationCenter.default.publisher(for: .ARCameraTrackingDidChange)) { output in
            if let state = output.userInfo?["state"] as? String { trackingStateText = state }
        }
        .onChange(of: controller.state) { newState in
            markerRenderer.applyStateColor(state: newState)
        }
    }

    private func ensureSession() { arManager.start() }

    private func hookCallbacks() {
        // Hide contact point marker globally per user request
        markerRenderer.setContactPointVisible(false)
    // Disable smoothing initially to compare raw anchor center
    markerRenderer.setSmoothingEnabled(false)
        arManager.onCueBallAnchorUpdate = { anchor in
            let isStable = stability.isStable(transform: anchor.transform, debug: debugMode)
            controller.updateAnchorIsStable(isStable)
            stabilityFrames = isStable ? (stabilityFrames + 1) : 0
            ballModel.anchorTransform = anchor.transform
            markerRenderer.update(anchorTransform: anchor.transform, contactPoint: contactPoint)
            lastAnchorTimestamp = CACurrentMediaTime()
        }
        arManager.onCueBallAnchorRemoved = {
            controller.signalAnchorLoss()
            markerRenderer.hideMarker()
        }
        // Frame rate estimation via display link
        let link = CADisplayLink(target: DisplayLinkProxy { dt in
            if lastFrameTime == 0 { lastFrameTime = dt; return }
            let delta = dt - lastFrameTime
            lastFrameTime = dt
            frameRateEstimate = delta > 0 ? (1.0 / delta) : 0
        }, selector: #selector(DisplayLinkProxy.tick(_:)))
        link.add(to: .main, forMode: .common)
    }

    private var debugPanel: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("State: \(controller.state)").font(.caption)
            Text("Stable Frames: \(stabilityFrames)").font(.caption)
            Text(String(format: "Δ: %.5f", stability.lastDelta)).font(.caption)
            if let adapt = stability.adaptiveThreshold {
                Text(String(format: "Adaptive Thresh: %.4f", adapt)).font(.caption)
            } else {
                Text("Adaptive Thresh: --").font(.caption)
            }
            Text("Samples: \(stability.sampleCount())").font(.caption)
            let age = CACurrentMediaTime() - lastAnchorTimestamp
            Text(String(format: "Anchor Age: %.2fs", age)).font(.caption)
            Text(String(format: "FPS: %.1f", frameRateEstimate)).font(.caption)
            Text("Tracking: \(trackingStateText)").font(.caption)
        }
        .padding(6)
        .background(.thinMaterial)
        .cornerRadius(6)
    }
}

// Helper to avoid retain cycle with CADisplayLink
final class DisplayLinkProxy: NSObject {
    private let handler: (TimeInterval) -> Void
    init(_ handler: @escaping (TimeInterval) -> Void) { self.handler = handler }
    @objc func tick(_ link: CADisplayLink) { handler(link.timestamp) }
}

extension Notification.Name {
    static let ARCameraTrackingDidChange = Notification.Name("ARCameraTrackingDidChange")
}
