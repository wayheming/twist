import CoreGraphics

/// Гучність і mute того, куди зараз іде звук: CoreAudio, а якщо вихід — монітор
/// без програмної гучності (HDMI/DisplayPort), то DDC динаміків цього монітора.
enum Speakers {
    static func volume() -> Double? {
        if let v = AudioDevice.volume(input: false) { return v }
        guard let display = monitor, let v = DDC.read(.volume, display: display), v.max > 0 else { return nil }
        return Double(v.cur) / Double(v.max)
    }

    @discardableResult
    static func setVolume(_ value: Double) -> Bool {
        if AudioDevice.setVolume(value, input: false) { return true }
        guard let display = monitor, let v = DDC.read(.volume, display: display), v.max > 0 else { return false }
        DDC.write(.volume, value: Int((min(max(value, 0), 1) * Double(v.max)).rounded()), display: display)
        return true
    }

    /// Перемикає mute; повертає новий стан (true = вимкнено) або nil, якщо не підтримується.
    /// Для монітора — через гучність (0 ↔ збережена): команду DDC mute (0x8D) Dell S3225QC ігнорує
    /// (перевірено: запис 1/2 не змінює ні звук, ні значення), а гучність приймає надійно.
    static func toggleMute() -> Bool? {
        if let muted = AudioDevice.isMuted(input: false), AudioDevice.setMuted(!muted, input: false) {
            return !muted
        }
        guard let display = monitor, let v = DDC.read(.volume, display: display), v.max > 0 else { return nil }
        if v.cur > 0 {
            savedMonitorVolume = v.cur
            DDC.write(.volume, value: 0, display: display)
            return true
        }
        DDC.write(.volume, value: savedMonitorVolume ?? v.max / 2, display: display)
        return false
    }

    private static var savedMonitorVolume: Int?

    /// Монітор, на який іде звук (назва аудіовиходу = назва екрана). Лише якщо CoreAudio гучністю не керує.
    static var monitor: CGDirectDisplayID? {
        guard AudioDevice.volume(input: false) == nil, let name = AudioDevice.outputName() else { return nil }
        return Screens.display(named: name)
    }
}
