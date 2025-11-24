import simd
import CoreGraphics

public struct ContactPointAdjuster {
    public static func adjust(contact: ContactPoint, dragDelta: CGSize, sensitivity: Float = 0.002) -> ContactPoint {
        // Simple heuristic: horizontal drag adjusts phi, vertical adjusts theta
        let dPhi = Float(dragDelta.width) * sensitivity
        let dTheta = Float(-dragDelta.height) * sensitivity
        var new = contact
        new.phi += dPhi
        new.theta = ContactPointMath.clampVisible(theta: new.theta + dTheta)
        return new
    }
}
