import SwiftUI
import ARKit
import SceneKit

public struct ARSceneView: UIViewRepresentable {
    public let session: ARSession
    public let scene: SCNScene
    public init(session: ARSession, scene: SCNScene) {
        self.session = session
        self.scene = scene
    }
    public func makeUIView(context: Context) -> ARSCNView {
        let v = ARSCNView(frame: .zero)
        v.automaticallyUpdatesLighting = true
        v.session = session
        v.scene = scene
        v.delegate = context.coordinator
        v.isUserInteractionEnabled = false // gestures handled separately if needed
        return v
    }
    public func updateUIView(_ uiView: ARSCNView, context: Context) {
        // scene & session references already set; nothing dynamic yet
    }
    public func makeCoordinator() -> Coordinator { Coordinator() }
    public final class Coordinator: NSObject, ARSCNViewDelegate {}
}
