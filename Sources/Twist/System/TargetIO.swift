import TwistCore

/// Читання/запис аналогових цілей (0…1).
enum TargetIO {
    static func current(_ target: AnalogTarget) -> Double {
        switch target {
        case .volume: AudioDevice.volume(input: false) ?? 0.5
        case .brightness: Brightness.get() ?? 0.5
        case .none: 0
        }
    }

    static func set(_ target: AnalogTarget, _ value: Double) {
        switch target {
        case .volume: AudioDevice.setVolume(value, input: false)
        case .brightness: Brightness.set(value)
        case .none: break
        }
    }
}
