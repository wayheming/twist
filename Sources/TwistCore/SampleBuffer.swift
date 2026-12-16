/// Кадр із міткою часу (секунди, монотонний годинник).
public struct Sample: Sendable {
    public var t: Double
    public var frame: ImuFrame

    public init(t: Double, frame: ImuFrame) {
        self.t = t
        self.frame = frame
    }
}

/// Останні N кадрів для графіків, частоти й піків.
public struct SampleBuffer: Sendable {
    public let capacity: Int
    public private(set) var samples: [Sample] = []

    public init(capacity: Int) { self.capacity = capacity }

    public mutating func append(_ sample: Sample) {
        samples.append(sample)
        // ponytail: removeFirst — O(n), але n ≈ 420; кільцевий індекс, якщо буфер колись виросте
        if samples.count > capacity { samples.removeFirst(samples.count - capacity) }
    }

    /// Кадрів за останню секунду (≈ Гц).
    public func rate(now: Double) -> Int {
        samples.reversed().prefix { now - $0.t <= 1 }.count
    }

    /// Максимальні |gyro| і |accel| з моменту `since`.
    public func peaks(since: Double) -> (gyro: Double, accel: Double) {
        var g = 0.0, a = 0.0
        for s in samples.reversed() {
            guard s.t >= since else { break }
            g = max(g, s.frame.gyroMagnitude)
            a = max(a, s.frame.accelMagnitude)
        }
        return (g, a)
    }
}
