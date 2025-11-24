import SwiftUI
import ARKit
import SceneKit

public struct ScanningView: View {
    let scene: SCNScene
    let session: ARSession
    public init(scene: SCNScene, session: ARSession) {
        self.scene = scene
        self.session = session
    }
    public var body: some View {
        ZStack {
            ARSceneView(session: session, scene: scene)
            VStack(spacing: 16) {
                ProgressView()
                Text("Position phone near cue ball…")
                    .font(.footnote)
                    .foregroundColor(.secondary)
            }
        }
    }
}
