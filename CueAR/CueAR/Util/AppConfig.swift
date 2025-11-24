import Foundation

public struct AppConfig {
    public static let stabilityFrameThreshold: Int = 30
    public static let emaAlpha: Float = 0.15
    public static let lostGraceSeconds: TimeInterval = 0.5
}
