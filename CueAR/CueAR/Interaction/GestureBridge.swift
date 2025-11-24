import SwiftUI

public struct GestureBridge: ViewModifier {
    let onDrag: (CGSize) -> Void
    public func body(content: Content) -> some View {
        content.gesture(DragGesture().onChanged { value in
            onDrag(value.translation)
        })
    }
}

public extension View {
    func contactPointDrag(onDrag: @escaping (CGSize) -> Void) -> some View {
        self.modifier(GestureBridge(onDrag: onDrag))
    }
}
