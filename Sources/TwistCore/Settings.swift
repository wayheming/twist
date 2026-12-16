/// Що плавно керується аналоговим джерелом.
public enum AnalogTarget: String, Codable, CaseIterable, Sendable {
    case none, volume, brightness
}

/// Коли аналогове керування активне.
public enum Activation: String, Codable, CaseIterable, Sendable {
    case whileButtonHeld, always
}

public enum AnalogSource: String, Codable, Sendable {
    case gyro, accel
}

/// Налаштування одного аналогового джерела (gyro або accel).
public struct AnalogConfig: Codable, Equatable, Sendable {
    public var target: AnalogTarget
    public var axis: Axis
    /// Gyro: градусів обертання на весь діапазон 0…1. Accel: градусів нахилу.
    public var fullRange: Double
    /// Gyro: °/с. Accel: градуси.
    public var deadzone: Double
    public var invert: Bool
    public var activation: Activation
    /// 0…1: згладжування фільтром 1€ (0 — вимкнено).
    public var smoothing: Double
    /// Обертання чи нахил; nil — за замовчуванням слоту (старі налаштування: картка gyro / картка accel).
    public var source: AnalogSource?

    public static let defaultSmoothing = 0.5

    public init(target: AnalogTarget, axis: Axis, fullRange: Double, deadzone: Double,
                invert: Bool = false, activation: Activation = .whileButtonHeld,
                smoothing: Double = AnalogConfig.defaultSmoothing) {
        self.target = target
        self.axis = axis
        self.fullRange = fullRange
        self.deadzone = deadzone
        self.invert = invert
        self.activation = activation
        self.smoothing = smoothing
    }

    // Нові поля — через decodeIfPresent, щоб старі settings.json не скидались до дефолтів.
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        target = try c.decode(AnalogTarget.self, forKey: .target)
        axis = try c.decode(Axis.self, forKey: .axis)
        fullRange = try c.decode(Double.self, forKey: .fullRange)
        deadzone = try c.decode(Double.self, forKey: .deadzone)
        invert = try c.decode(Bool.self, forKey: .invert)
        activation = try c.decode(Activation.self, forKey: .activation)
        smoothing = try c.decodeIfPresent(Double.self, forKey: .smoothing) ?? Self.defaultSmoothing
        source = try c.decodeIfPresent(AnalogSource.self, forKey: .source)
    }

    /// Типові діапазон і мертва зона для джерела (при перемиканні джерела в UI).
    public static func defaults(for source: AnalogSource) -> (fullRange: Double, deadzone: Double) {
        source == .gyro ? (defaultGyro.fullRange, defaultGyro.deadzone) : (defaultAccel.fullRange, defaultAccel.deadzone)
    }

    public static let defaultGyro = AnalogConfig(target: .volume, axis: .z, fullRange: 270, deadzone: 15)
    public static let defaultAccel = AnalogConfig(target: .brightness, axis: .x, fullRange: 60, deadzone: 3)
}

/// Дискретна дія на подію кнопки.
public enum Action: Codable, Hashable, Sendable {
    case none, toggleMute, toggleMic, playPause, nextTrack, previousTrack
    case shell(String)
    case open(String)
}

/// Біндинги кнопки: загальні («будь-яка поза») + перевизначення для конкретних поз.
/// Немає перевизначення → діє загальний бінд патерну.
public struct ButtonBindings: Codable, Equatable, Sendable {
    /// Ключ — `ButtonEvent.rawValue`.
    public var any: [String: Action]
    /// Ключ — `"<Pose.rawValue>.<ButtonEvent.rawValue>"`.
    public var poses: [String: Action] = [:]

    public init() {
        any = [ButtonEvent.click.rawValue: .toggleMute,
               ButtonEvent.doubleClick.rawValue: .toggleMic,
               ButtonEvent.hold.rawValue: .playPause]
    }

    /// Загальний бінд патерну (для будь-якої пози).
    public subscript(event: ButtonEvent) -> Action {
        get { any[event.rawValue] ?? .none }
        set { any[event.rawValue] = newValue }
    }

    /// Перевизначення для пози; nil — успадковується загальний.
    public subscript(pose: Pose, event: ButtonEvent) -> Action? {
        get { poses["\(pose.rawValue).\(event.rawValue)"] }
        set { poses["\(pose.rawValue).\(event.rawValue)"] = newValue }
    }

    public func resolve(_ event: ButtonEvent, pose: Pose?) -> Action {
        if let pose, let action = self[pose, event] { return action }
        return self[event]
    }
}

public struct Settings: Codable, Equatable, Sendable {
    public var enabled = true
    public var gyro = AnalogConfig.defaultGyro
    public var accel = AnalogConfig.defaultAccel
    public var button = ButtonBindings()

    public init() {}
}
