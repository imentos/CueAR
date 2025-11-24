import simd

public struct EMAPoseFilter {
    public var alpha: Float = 0.15
    private var last: simd_float3?
    public init(alpha: Float = 0.15) { self.alpha = alpha }
    public mutating func apply(_ p: simd_float3) -> simd_float3 {
        guard let l = last else { last = p; return p }
        let v = l + alpha * (p - l)
        last = v
        return v
    }
    public mutating func reset() { last = nil }
}
