import SwiftUI
import SceneKit
import ARKit

public struct AdjustablePracticeView: View {
    let scene: SCNScene
    let session: ARSession
    @Binding var contactPoint: ContactPoint
    let onEndAdjust: (() -> Void)?

    public init(scene: SCNScene, session: ARSession, contactPoint: Binding<ContactPoint>, onEndAdjust: (() -> Void)? = nil) {
        self.scene = scene
        self.session = session
        self._contactPoint = contactPoint
        self.onEndAdjust = onEndAdjust
    }

    public var body: some View {
        ZStack(alignment: .topTrailing) {
            ARSceneView(session: session, scene: scene)
                .contactPointDrag { delta in
                    contactPoint = ContactPointAdjuster.adjust(contact: contactPoint, dragDelta: delta)
                }
            Button("Done") { onEndAdjust?() }
                .buttonStyle(.borderedProminent)
                .padding()
        }
    }
}
