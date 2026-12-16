import TwistCore

/// Читання/запис аналогових цілей (0…1). Яскравість — екрана під мишкою.
enum TargetIO {
    static func current(_ target: AnalogTarget) -> Double {
        switch target {
        case .volume: Speakers.volume() ?? 0.5
        case .brightness: Brightness.get(display: Screens.underMouse) ?? 0.5
        case .none: 0
        }
    }

    /// false — ціль недоступна (напр. монітор без DDC/CI).
    static func set(_ target: AnalogTarget, _ value: Double) -> Bool {
        switch target {
        case .volume: Speakers.setVolume(value)
        case .brightness: Brightness.set(value, display: Screens.underMouse)
        case .none: true
        }
    }
}
