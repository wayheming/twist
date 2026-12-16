import AppKit
import ApplicationServices

/// Медіаклавіші (як F7–F9 на клавіатурі). Потрібен дозвіл Accessibility.
enum MediaKeys {
    enum Key: Int {
        case play = 16, next = 17, previous = 18  // NX_KEYTYPE_*
    }

    static func press(_ key: Key) {
        post(key, down: true)
        post(key, down: false)
    }

    static var isTrusted: Bool { AXIsProcessTrusted() }

    /// Показує системний запит дозволу Accessibility.
    static func requestAccess() {
        let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
        AXIsProcessTrustedWithOptions(options)
    }

    private static func post(_ key: Key, down: Bool) {
        let state = down ? 0xA : 0xB
        let event = NSEvent.otherEvent(
            with: .systemDefined, location: .zero,
            modifierFlags: NSEvent.ModifierFlags(rawValue: UInt(state << 8)),
            timestamp: 0, windowNumber: 0, context: nil,
            subtype: 8, data1: (key.rawValue << 16) | (state << 8), data2: -1)
        event?.cgEvent?.post(tap: .cghidEventTap)
    }
}
