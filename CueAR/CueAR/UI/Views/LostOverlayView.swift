import SwiftUI

public struct LostOverlayView: View {
    let onRetry: (() -> Void)?
    public init(onRetry: (() -> Void)? = nil) { self.onRetry = onRetry }
    public var body: some View {
        VStack(spacing: 12) {
            Text("Ball lost – Reacquire")
                .font(.headline)
            Button("Retry") { onRetry?() }
                .buttonStyle(.borderedProminent)
        }
        .padding(24)
        .background(.ultraThinMaterial)
        .cornerRadius(16)
    }
}
