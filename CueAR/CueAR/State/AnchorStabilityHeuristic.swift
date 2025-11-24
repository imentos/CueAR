import Foundation
import simd

public struct AnchorStabilityHeuristic {
    private var lastPosition: simd_float3?
    public var lastDelta: Float = 0
    private var recentDeltas: [Float] = []
    private let maxSamples = 120
    public var adaptiveThreshold: Float?
    public var adaptationEnabled: Bool = true
    public var minimumBaseThreshold: Float = 0.002
    public mutating func isStable(transform: simd_float4x4, linearThreshold: Float = 0.002, debug: Bool = false) -> Bool {
        let pos = simd_float3(transform.columns.3.x, transform.columns.3.y, transform.columns.3.z)
        defer { lastPosition = pos }
        guard let last = lastPosition else { return false }
        let delta = simd_length(pos - last)
        lastDelta = delta
        // Collect samples for adaptive thresholding
        if adaptationEnabled {
            recentDeltas.append(delta)
            if recentDeltas.count > maxSamples { recentDeltas.removeFirst(recentDeltas.count - maxSamples) }
            if recentDeltas.count >= 30 { // enough data
                // Use median * factor to derive threshold
                let sorted = recentDeltas.sorted()
                let median = sorted[sorted.count/2]
                let derived = max(minimumBaseThreshold, median * 2.2) // factor tuned
                adaptiveThreshold = derived
            }
        }
        let thresholdToUse = adaptiveThreshold ?? linearThreshold
        let stable = delta < linearThreshold
        let adaptiveStable = delta < thresholdToUse
        if debug {
            print("[Stability] delta=\(String(format: "%.6f", delta)) base=\(String(format: "%.4f", linearThreshold)) adaptive=\(adaptiveThreshold != nil ? String(format: "%.4f", thresholdToUse) : "nil") stableBase=\(stable) stableAdaptive=\(adaptiveStable)")
        }
        return adaptiveStable
    }
    public func sampleCount() -> Int { recentDeltas.count }
    public mutating func reset() {
        lastPosition = nil
        recentDeltas.removeAll()
        adaptiveThreshold = nil
        lastDelta = 0
    }
}
