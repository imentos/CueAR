import SceneKit
import simd

public final class MarkerRenderer {
    private let scene: SCNScene
    private let markerNode: SCNNode
    private var ballNode: SCNNode?
    private var emaFilter = EMAPoseFilter()
    private let radius: Float
    private var bboxNode: SCNNode?
    public var showBoundingBox = true
    // Adjust sphere visibility when debug enabled/disabled
    private var originalSphereAlpha: CGFloat = 0.25
    private var sphereMaterial: SCNMaterial?
    private var centerNode: SCNNode?
    private var showContactPoint: Bool = true
    private var smoothingEnabled: Bool = true

    public init(scene: SCNScene = SCNScene(), radius: Float = BallModel.standardRadiusMeters) {
        self.scene = scene
        self.radius = radius
        self.markerNode = MarkerRenderer.makeMarkerNode()
        scene.rootNode.addChildNode(markerNode)
        // Create a translucent sphere to visualize the ball center automatically
    let sphere = SCNSphere(radius: CGFloat(radius))
        let mat = SCNMaterial()
    mat.diffuse.contents = UIColor.systemBlue.withAlphaComponent(originalSphereAlpha)
        mat.lightingModel = .physicallyBased
        mat.isDoubleSided = true
        sphere.materials = [mat]
        sphereMaterial = mat
        sphere.firstMaterial?.lightingModel = .physicallyBased
        sphere.firstMaterial?.isDoubleSided = true
        let ballCenterNode = SCNNode(geometry: sphere)
        attachBallNode(ballCenterNode)
        // Add a small center dot for clarity
        let centerGeom = SCNSphere(radius: CGFloat(radius * 0.15))
        let centerMat = SCNMaterial()
        centerMat.diffuse.contents = UIColor.white
        centerGeom.materials = [centerMat]
        let cNode = SCNNode(geometry: centerGeom)
        cNode.position = SCNVector3(0, 0, 0)
        ballCenterNode.addChildNode(cNode)
        centerNode = cNode
    }

    private static func makeMarkerNode() -> SCNNode {
        let geom = SCNCylinder(radius: 0.005, height: 0.0005)
        geom.firstMaterial?.diffuse.contents = UIColor.systemRed
        let node = SCNNode(geometry: geom)
        node.eulerAngles.x = -.pi / 2 // face camera (flat)
        node.isHidden = true
        return node
    }

    public func attachBallNode(_ node: SCNNode) {
        ballNode?.removeFromParentNode()
        ballNode = node
        scene.rootNode.addChildNode(node)
        if markerNode.parent != node { node.addChildNode(markerNode) }
    }

    public func update(anchorTransform: simd_float4x4, contactPoint: ContactPoint) {
        guard let ballNode = ballNode else { return }
        // Extract anchor translation (object center)
        let anchorPos = SIMD3<Float>(anchorTransform.columns.3.x,
                                     anchorTransform.columns.3.y,
                                     anchorTransform.columns.3.z)
        let chosenPos: SIMD3<Float>
        if smoothingEnabled { chosenPos = emaFilter.apply(anchorPos) } else { chosenPos = anchorPos }
    // Preserve anchor rotation/orientation but replace translation with (optionally smoothed) center
        var adjusted = anchorTransform
    adjusted.columns.3.x = chosenPos.x
    adjusted.columns.3.y = chosenPos.y
    adjusted.columns.3.z = chosenPos.z
        ballNode.simdTransform = adjusted
        if showContactPoint {
            markerNode.isHidden = false
            let localDir = ContactPointMath.localUnitVector(theta: contactPoint.theta, phi: contactPoint.phi)
            markerNode.position = SCNVector3(localDir.x * radius, localDir.y * radius, localDir.z * radius)
        } else {
            markerNode.isHidden = true
        }

        // Alignment debug removed per request.

        if showBoundingBox {
            updateBoundingBox(anchorTransform: adjusted)
        } else {
            bboxNode?.isHidden = true
        }
    }

    private func updateBoundingBox(anchorTransform: simd_float4x4) {
        // If we already have a bbox node, just update transform
        if let bbox = bboxNode {
            bbox.simdTransform = anchorTransform
            bbox.isHidden = false
            return
        }
        // Approximate cube sized to ball diameter for now; could be replaced by referenceObject.extent passed in externally.
        let diameter = radius * 2
        let box = SCNBox(width: CGFloat(diameter), height: CGFloat(diameter), length: CGFloat(diameter), chamferRadius: 0)
        let mat = SCNMaterial()
        mat.diffuse.contents = UIColor.systemGreen.withAlphaComponent(0.08)
        mat.emission.contents = UIColor.systemGreen
        mat.isDoubleSided = true
        mat.fillMode = .lines // wireframe
        box.materials = [mat]
        let node = SCNNode(geometry: box)
        node.simdTransform = anchorTransform
        scene.rootNode.addChildNode(node)
        bboxNode = node
    }

    public func setDebugVisible(_ visible: Bool) {
        showBoundingBox = visible
        bboxNode?.isHidden = !visible
        // Adjust sphere translucency to aid alignment
        if let mat = sphereMaterial {
            let baseColor = (mat.diffuse.contents as? UIColor) ?? .systemBlue
            // Keep opaque; if debug not visible, slightly dim
            mat.diffuse.contents = visible ? baseColor : baseColor.withAlphaComponent(0.85)
        }
    }

    public func setBallColor(_ color: UIColor, alpha: CGFloat? = nil) {
        guard let mat = sphereMaterial else { return }
        let a = alpha ?? originalSphereAlpha
        mat.diffuse.contents = color.withAlphaComponent(a)
    }

    public func applyStateColor(state: TrainerState) {
        // Use translucent colors to keep anchor center and debug nodes visible
        switch state {
        case .scanning:
            setBallColor(.systemYellow, alpha: originalSphereAlpha)
        case .locked:
            setBallColor(.systemGreen, alpha: originalSphereAlpha)
        case .lost:
            setBallColor(.systemRed, alpha: originalSphereAlpha)
        }
    }

    public func setContactPointVisible(_ visible: Bool) {
        showContactPoint = visible
        markerNode.isHidden = !visible
    }

    public func setSmoothingEnabled(_ enabled: Bool) { smoothingEnabled = enabled }
    // Alignment debug removed; stub retained for compatibility if callers still invoke.
    public func setAlignmentDebug(_ enabled: Bool) { /* no-op */ }

    // Removed alignment helper methods and formatting.

    public func hideMarker() { markerNode.isHidden = true }
    public func sceneRoot() -> SCNScene { scene }
    public func currentBallTransform() -> simd_float4x4? { ballNode?.simdTransform }
}
