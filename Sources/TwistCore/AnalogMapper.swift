/// Перетворює кадри IMU на значення цілі (0…1).
/// Gyro — «ручка»: швидкість обертання інтегрується. Accel — «повзунок»: зміна кута від моменту зачеплення.
/// При зачепленні стартує з поточного системного значення (`current()`), щоб не було стрибка.
public struct AnalogMapper {
    public let source: AnalogSource
    private var engaged = false
    private var value = 0.0
    private var baseAngle = 0.0
    private var baseValue = 0.0

    public init(source: AnalogSource) { self.source = source }

    /// Нове значення, якщо воно змінилося в цьому кадрі; інакше nil.
    public mutating func update(frame: ImuFrame, dt: Double, active: Bool,
                                config: AnalogConfig, current: () -> Double) -> Double? {
        guard active, config.target != .none, config.fullRange > 0 else {
            engaged = false
            return nil
        }
        let sign = config.invert ? -1.0 : 1.0
        switch source {
        case .gyro:
            if !engaged {
                engaged = true
                value = current()
            }
            let rate = frame.gyro[config.axis.rawValue] * sign
            guard abs(rate) >= config.deadzone else { return nil }
            value = clamp(value + rate * dt / config.fullRange)
            return value
        case .accel:
            let angle = frame.tilt(config.axis)
            if !engaged {
                engaged = true
                baseAngle = angle
                baseValue = current()
                return nil
            }
            let delta = (angle - baseAngle) * sign
            guard abs(delta) >= config.deadzone else { return nil }
            let effective = delta > 0 ? delta - config.deadzone : delta + config.deadzone
            value = clamp(baseValue + effective / config.fullRange)
            return value
        }
    }

    private func clamp(_ v: Double) -> Double { min(max(v, 0), 1) }
}
