/// Патерн натискання кнопки капсули.
public enum ButtonEvent: String, Codable, CaseIterable, Sendable {
    case click, doubleClick, tripleClick, hold, longHold
}

/// Перетворює стан кнопки з кадрів (~52 Гц) на патерни натискання.
/// Кліки рахуються в серії; серія закривається паузою > `seriesGap` (або одразу на третьому кліку).
/// Якщо під час натискання аналогове керування змінило значення (`consume()`), натискання ігнорується.
public struct ButtonClassifier {
    public var clickMax = 0.3     // с: довше — вже не клік
    public var seriesGap = 0.35   // с: пауза, після якої серія кліків закривається
    public var holdMin = 0.5      // с: утримання
    public var longHoldMin = 2.0  // с: довге утримання

    public private(set) var isDown = false
    private var downAt = 0.0
    private var consumed = false
    private var clicks = 0
    private var lastReleaseAt = 0.0

    public init() {}

    /// Аналог використано під час поточного натискання — подія не спрацює.
    public mutating func consume() { consumed = true }

    public mutating func update(pressed: Bool, now: Double) -> [ButtonEvent] {
        var events: [ButtonEvent] = []
        if clicks > 0, now - lastReleaseAt > seriesGap {
            events.append(clicks == 1 ? .click : .doubleClick)
            clicks = 0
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
                clicks += 1
                lastReleaseAt = now
                if clicks == 3 {
                    events.append(.tripleClick)
                    clicks = 0
                }
            } else if duration >= longHoldMin {
                events.append(.longHold)
            } else if duration >= holdMin {
                events.append(.hold)
            }
        }
        return events
    }
}
