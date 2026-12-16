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

    public init(target: AnalogTarget, axis: Axis, fullRange: Double, deadzone: Double,
                invert: Bool = false, activation: Activation = .whileButtonHeld) {
        self.target = target
        self.axis = axis
        self.fullRange = fullRange
        self.deadzone = deadzone
        self.invert = invert
        self.activation = activation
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

public struct ButtonBindings: Codable, Equatable, Sendable {
    public var click: Action = .toggleMute
    public var doubleClick: Action = .toggleMic
    public var hold: Action = .playPause

    public init() {}

    public subscript(event: ButtonEvent) -> Action {
        get {
            switch event {
            case .click: click
            case .doubleClick: doubleClick
            case .hold: hold
            }
        }
        set {
            switch event {
            case .click: click = newValue
            case .doubleClick: doubleClick = newValue
            case .hold: hold = newValue
            }
        }
    }
}

public struct Settings: Codable, Equatable, Sendable {
    public var enabled = true
    public var gyro = AnalogConfig.defaultGyro
    public var accel = AnalogConfig.defaultAccel
    public var button = ButtonBindings()

    public init() {}
}
