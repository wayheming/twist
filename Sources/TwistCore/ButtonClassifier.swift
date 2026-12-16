/// Подія кнопки капсули.
public enum ButtonEvent: String, Codable, CaseIterable, Sendable {
    case click, doubleClick, hold
}

/// Перетворює стан кнопки з кадрів (~52 Гц) на click / doubleClick / hold.
/// Якщо під час натискання аналогове керування змінило значення (`consume()`), подія не видається.
public struct ButtonClassifier {
    public var clickMax = 0.3       // с: довше — вже не клік
    public var doubleWindow = 0.35  // с: очікування другого кліку
    public var holdMin = 0.5        // с: утримання

    public private(set) var isDown = false
    private var downAt = 0.0
    private var consumed = false
    private var pendingClickAt: Double?

    public init() {}

    /// Аналог використано під час поточного натискання — клік/утримання не спрацюють.
    public mutating func consume() { consumed = true }

    public mutating func update(pressed: Bool, now: Double) -> [ButtonEvent] {
        var events: [ButtonEvent] = []
        if let p = pendingClickAt, now - p > doubleWindow {
            events.append(.click)
            pendingClickAt = nil
        }
        if pressed && !isDown {
            isDown = true
            downAt = now
            consumed = false
        } else if !pressed && isDown {
            isDown = false
            let duration = now - downAt
            guard !consumed else { return events }
            if duration <= clickMax {
                if pendingClickAt != nil {
                    events.append(.doubleClick)
                    pendingClickAt = nil
                } else {
                    pendingClickAt = now
                }
            } else if duration >= holdMin {
                events.append(.hold)
            }
        }
        return events
    }
}
