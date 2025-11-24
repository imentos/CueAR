import Foundation
import Combine

public final class TrainerController: ObservableObject {
    @Published public private(set) var state: TrainerState = .scanning
    private var stabilityFrames: Int = 0
    private let stabilityThreshold: Int
    private var onStateChange: ((TrainerState) -> Void)?

    public init(stabilityThreshold: Int = 30, onStateChange: ((TrainerState) -> Void)? = nil) {
        self.stabilityThreshold = stabilityThreshold
        self.onStateChange = onStateChange
    }

    public func updateAnchorIsStable(_ isStable: Bool) {
        switch state {
        case .scanning:
            if isStable { stabilityFrames += 1 } else { stabilityFrames = 0 }
            if stabilityFrames >= stabilityThreshold { transition(to: .locked) }
        case .locked:
            // remain until loss signaled externally
            break
        case .lost:
            // ignore stability until reacquire triggered
            break
        }
    }

    public func signalAnchorLoss() {
        switch state {
        case .locked, .scanning:
            transition(to: .lost)
        case .lost:
            break
        }
    }

    public func attemptReacquire() {
        stabilityFrames = 0
        transition(to: .scanning)
    }

    // Public restart for external UI to re-initiate scanning (clears stability counter)
    public func restartScanning() {
        stabilityFrames = 0
        transition(to: .scanning)
    }

    private func transition(to newState: TrainerState) {
        guard newState != state else { return }
        print("[TrainerController] Transition \(state) -> \(newState)")
        state = newState
        onStateChange?(newState)
    }
}
