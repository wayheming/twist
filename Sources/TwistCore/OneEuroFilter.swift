import Foundation

/// Фільтр 1€ (Casiez et al., 2012): адаптивне згладжування.
/// Повільний рух → низька частота зрізу (тремтіння зникає); швидкий → висока (мало затримки).
public struct OneEuroFilter: Sendable {
    public var minCutoff: Double   // Гц на повільних рухах: менше — плавніше
    public var beta: Double        // наскільки швидкість піднімає частоту зрізу
    public var derivativeCutoff = 1.0

    private var last: Double?
    private var derivative = 0.0

    public init(minCutoff: Double, beta: Double) {
        self.minCutoff = minCutoff
        self.beta = beta
    }

    /// `smoothing` 0…1 зі слайдера: 0 — без фільтра, 1 — максимально плавно.
    public init(smoothing: Double) {
        let s = min(max(smoothing, 0), 1)
        // ponytail: емпірична шкала для кутів/°/с при 52 Гц; підкрутити тут, якщо відчуття не те
        self.init(minCutoff: s == 0 ? .infinity : 6 * pow(0.03, s), beta: 0.02)
    }

    public mutating func reset() {
        last = nil
        derivative = 0
    }

    public mutating func filter(_ value: Double, dt: Double) -> Double {
        guard let previous = last, dt > 0, minCutoff.isFinite else {
            last = value
            return value
        }
        let a = Self.alpha(cutoff: derivativeCutoff, dt: dt)
        derivative = a * (value - previous) / dt + (1 - a) * derivative
        let cutoff = minCutoff + beta * abs(derivative)
        let result = previous + Self.alpha(cutoff: cutoff, dt: dt) * (value - previous)
        last = result
        return result
    }

    private static func alpha(cutoff: Double, dt: Double) -> Double {
        let tau = 1 / (2 * .pi * cutoff)
        return 1 / (1 + tau / dt)
    }
}
