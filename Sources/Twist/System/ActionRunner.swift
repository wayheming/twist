import AppKit
import TwistCore

/// Виконує дискретну дію; повертає, що сталося (для попапа і журналу).
enum ActionRunner {
    static func run(_ action: Action) -> Feedback {
        switch action {
        case .none:
            return Feedback(symbol: "circle.slash", text: "Нічого")
        case .toggleMute:
            guard let muted = Speakers.toggleMute() else { return .warn("Аудіовихід не підтримує mute") }
            return muted ? Feedback(symbol: "speaker.slash.fill", text: "Звук вимкнено")
                         : Feedback(symbol: "speaker.wave.2.fill", text: "Звук увімкнено")
        case .toggleMic:
            return Microphone.toggle() ? Feedback(symbol: "mic.slash.fill", text: "Мікрофон вимкнено")
                                       : Feedback(symbol: "mic.fill", text: "Мікрофон увімкнено")
        case .playPause:
            return media(.play, Feedback(symbol: "playpause.fill", text: "Play / Pause"))
        case .nextTrack:
            return media(.next, Feedback(symbol: "forward.fill", text: "Наступний трек"))
        case .previousTrack:
            return media(.previous, Feedback(symbol: "backward.fill", text: "Попередній трек"))
        case .shell(let command):
            // Команду вводить сам користувач у своїх налаштуваннях — це його власний скрипт.
            let process = Process()
            process.executableURL = URL(fileURLWithPath: "/bin/zsh")
            process.arguments = ["-lc", command]
            do {
                try process.run()
                return Feedback(symbol: "terminal.fill", text: command)
            } catch {
                return .warn(error.localizedDescription)
            }
        case .open(let target):
            let url = target.contains("://") ? URL(string: target) : URL(fileURLWithPath: (target as NSString).expandingTildeInPath)
            guard let url, NSWorkspace.shared.open(url) else { return .warn("Не вдалося відкрити \(target)") }
            return Feedback(symbol: "arrow.up.forward.app.fill", text: url.deletingPathExtension().lastPathComponent)
        }
    }

    private static func media(_ key: MediaKeys.Key, _ feedback: Feedback) -> Feedback {
        guard MediaKeys.isTrusted else {
            MediaKeys.requestAccess()
            return .warn("Дай Twist дозвіл Accessibility для медіаклавіш")
        }
        MediaKeys.press(key)
        return feedback
    }
}
