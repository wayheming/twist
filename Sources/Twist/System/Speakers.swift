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
    static func toggleMute() -> Bool? {
        if let muted = AudioDevice.isMuted(input: false), AudioDevice.setMuted(!muted, input: false) {
            return !muted
        }
        guard let display = monitor, let v = DDC.read(.mute, display: display, fresh: true) else { return nil }
        // MCCS 0x8D: 1 = mute, 2 = unmute
        let mute = v.cur != 1
        DDC.write(.mute, value: mute ? 1 : 2, display: display)
        return mute
    }

    /// Монітор, на який іде звук (назва аудіовиходу = назва екрана). Лише якщо CoreAudio гучністю не керує.
    private static var monitor: CGDirectDisplayID? {
        guard AudioDevice.volume(input: false) == nil, let name = AudioDevice.outputName() else { return nil }
        return Screens.display(named: name)
    }
}
