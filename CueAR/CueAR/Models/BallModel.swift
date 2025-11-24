import simd

public struct BallModel {
    public static let standardRadiusMeters: Float = 0.028575 // 57.15 mm diameter / 2
    public var anchorTransform: simd_float4x4 = matrix_identity_float4x4
    public init() {}
}
