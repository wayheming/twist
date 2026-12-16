import Foundation

/// Вісь сенсора капсули.
public enum Axis: Int, Codable, CaseIterable, Sendable {
    case x, y, z
}

/// Один кадр IMU: gyro у °/с, accel у g, стан кнопки.
public struct ImuFrame: Equatable, Sendable {
    public var gyro: SIMD3<Double>
    public var accel: SIMD3<Double>
    public var button: Bool

    public init(gyro: SIMD3<Double>, accel: SIMD3<Double>, button: Bool) {
        self.gyro = gyro
        self.accel = accel
        self.button = button
    }

    public static let rest = ImuFrame(gyro: .zero, accel: SIMD3(0, 0, 1), button: false)

    public var gyroMagnitude: Double { (gyro * gyro).sum().squareRoot() }
    public var accelMagnitude: Double { (accel * accel).sum().squareRoot() }

    /// Кут нахилу осі відносно горизонту, градуси (−90…90).
    public func tilt(_ axis: Axis) -> Double {
        let m = accelMagnitude
        guard m > 0 else { return 0 }
        return asin(min(max(accel[axis.rawValue] / m, -1), 1)) * 180 / .pi
    }
}
