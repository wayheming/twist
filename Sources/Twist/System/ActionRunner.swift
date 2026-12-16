import AppKit
import TwistCore

/// Виконує дискретну дію; повертає короткий опис для журналу подій.
enum ActionRunner {
    static func run(_ action: Action) -> String {
        switch action {
        case .none:
            return "нічого"
        case .toggleMute:
            let mute = !(AudioDevice.isMuted(input: false) ?? false)
            guard AudioDevice.setMuted(mute, input: false) else { return "⚠️ пристрій не підтримує mute" }
            return mute ? "🔇 звук вимкнено" : "🔊 звук увімкнено"
        case .toggleMic:
            return Microphone.toggle() ? "🎙️ мікрофон вимкнено" : "🎙️ мікрофон увімкнено"
        case .playPause:
            return media(.play, "⏯️ play/pause")
        case .nextTrack:
            return media(.next, "⏭️ наступний трек")
        case .previousTrack:
            return media(.previous, "⏮️ попередній трек")
        case .shell(let command):
            // Команду вводить сам користувач у своїх налаштуваннях — це його власний скрипт.
            let process = Process()
            process.executableURL = URL(fileURLWithPath: "/bin/zsh")
            process.arguments = ["-lc", command]
            do {
                try process.run()
                return "💻 \(command)"
            } catch {
                return "⚠️ \(error.localizedDescription)"
            }
        case .open(let target):
            let url = target.contains("://") ? URL(string: target) : URL(fileURLWithPath: (target as NSString).expandingTildeInPath)
            guard let url, NSWorkspace.shared.open(url) else { return "⚠️ не вдалося відкрити \(target)" }
            return "🔗 \(target)"
        }
    }

    private static func media(_ key: MediaKeys.Key, _ label: String) -> String {
        guard MediaKeys.isTrusted else {
            MediaKeys.requestAccess()
            return "⚠️ дай Twist дозвіл Accessibility для медіаклавіш"
        }
        MediaKeys.press(key)
        return label
    }
}
