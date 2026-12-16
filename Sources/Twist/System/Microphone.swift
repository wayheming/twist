/// Вимкнення мікрофона: апаратний mute входу, а якщо пристрій його не має — вхідна гучність 0 і відновлення.
enum Microphone {
    private static var savedVolume: Double?

    /// Перемикає стан; повертає true, якщо мікрофон тепер вимкнено.
    static func toggle() -> Bool {
        if let muted = AudioDevice.isMuted(input: true), AudioDevice.setMuted(!muted, input: true) {
            return !muted
        }
        let volume = AudioDevice.volume(input: true) ?? 0
        if volume > 0 {
            savedVolume = volume
            AudioDevice.setVolume(0, input: true)
            return true
        }
        AudioDevice.setVolume(savedVolume ?? 0.75, input: true)
        return false
    }
}
