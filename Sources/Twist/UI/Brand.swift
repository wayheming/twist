import AppKit

/// Зображення з `Twist.app/Contents/Resources` (кладе `build.sh`). Без бандла (swift run) — nil, UI показує заглушки.
enum Brand {
    static let photo = NSImage(named: "triki")
    static let wordmark = NSImage(named: "wordmark")
    static let menubar: NSImage? = {
        guard let image = NSImage(named: "menubar") else { return nil }
        image.size = NSSize(width: 18, height: 18)
        image.isTemplate = true
        return image
    }()
}
