import SwiftUI
import SceneKit
import ARKit

public struct PracticeView: View {
    let scene: SCNScene
    let session: ARSession
    let onAdjustToggle: (() -> Void)?
    @State private var showTooltip = true

    public init(scene: SCNScene, session: ARSession, onAdjustToggle: (() -> Void)? = nil) {
        self.scene = scene
        self.session = session
        self.onAdjustToggle = onAdjustToggle
    }

    public var body: some View {
        ZStack(alignment: .topTrailing) {
            ARSceneView(session: session, scene: scene)
            VStack(alignment: .trailing, spacing: 8) {
                if showTooltip {
                    Text("Drag to adjust contact point")
                        .font(.caption2)
                        .padding(6)
                        .background(.ultraThinMaterial)
                        .cornerRadius(6)
                        .onAppear { DispatchQueue.main.asyncAfter(deadline: .now() + 3) { showTooltip = false } }
                }
                Button("Adjust") { onAdjustToggle?() }
                    .buttonStyle(.borderedProminent)
            }.padding()
        }
    }
}
