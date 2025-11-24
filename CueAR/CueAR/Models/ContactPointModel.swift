import simd

public struct ContactPoint: Equatable {
    public var theta: Float // polar angle from +Z axis (front toward camera assumption adjustable later)
    public var phi: Float   // azimuthal angle around vertical axis
    public init(theta: Float = .pi/8, phi: Float = 0) {
        self.theta = theta
        self.phi = phi
    }
}

public struct ContactPointMath {
    // Convert spherical (theta, phi) to local Cartesian on unit sphere
    public static func localUnitVector(theta: Float, phi: Float) -> simd_float3 {
        let x = sin(theta) * cos(phi)
        let y = sin(theta) * sin(phi)
        let z = cos(theta)
        return simd_float3(x, y, z)
    }

    // Apply radius and transform to world space
    public static func worldPosition(anchor: simd_float4x4, contact: ContactPoint, radius: Float) -> simd_float3 {
        let local = localUnitVector(theta: contact.theta, phi: contact.phi) * radius
        let world = anchor * simd_float4(local, 1)
        return simd_float3(world.x, world.y, world.z)
    }

    // Clamp visibility (limit theta to front hemisphere + margin)
    public static func clampVisible(theta: Float, maxTheta: Float = .pi/2 + 0.3) -> Float {
        return min(theta, maxTheta)
    }
}
