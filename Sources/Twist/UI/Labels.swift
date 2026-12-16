import TwistCore

// Українські назви для UI і журналу.

extension ButtonEvent {
    var title: String {
        switch self {
        case .click: "Клік"
        case .doubleClick: "Подвійний клік"
        case .tripleClick: "Потрійний клік"
        case .hold: "Утримання"
        case .longHold: "Довге утримання (2 с)"
        }
    }

    var emoji: String {
        switch self {
        case .click: "👆"
        case .doubleClick: "✌️"
        case .tripleClick: "🤟"
        case .hold: "✊"
        case .longHold: "⏳"
        }
    }
}

extension Pose {
    var title: String {
        switch self {
        case .faceUp: "Лого вгору"
        case .faceDown: "Лого вниз"
        case .left: "На лівому боці"
        case .right: "На правому боці"
        case .forward: "Нахил вперед"
        case .back: "Нахил назад"
        }
    }

    /// Коротко — для перемикача.
    var short: String {
        switch self {
        case .faceUp: "Вгору"
        case .faceDown: "Вниз"
        case .left: "Ліво"
        case .right: "Право"
        case .forward: "Вперед"
        case .back: "Назад"
        }
    }

    var emoji: String {
        switch self {
        case .faceUp: "⬆️"
        case .faceDown: "⬇️"
        case .left: "⬅️"
        case .right: "➡️"
        case .forward: "↗️"
        case .back: "↙️"
        }
    }
}

extension AnalogTarget {
    var title: String {
        switch self {
        case .none: "— Нічого"
        case .volume: "🔊 Гучність"
        case .brightness: "☀️ Яскравість"
        }
    }
}

extension Axis {
    var title: String { ["X", "Y", "Z"][rawValue] }
}

/// Тип дії для пікера (дія без параметра).
enum ActionKind: String, CaseIterable, Identifiable {
    case none, toggleMute, toggleMic, playPause, nextTrack, previousTrack, shell, open
    var id: Self { self }

    init(_ action: Action) {
        switch action {
        case .none: self = .none
        case .toggleMute: self = .toggleMute
        case .toggleMic: self = .toggleMic
        case .playPause: self = .playPause
        case .nextTrack: self = .nextTrack
        case .previousTrack: self = .previousTrack
        case .shell: self = .shell
        case .open: self = .open
        }
    }

    func make(payload: String) -> Action {
        switch self {
        case .none: .none
        case .toggleMute: .toggleMute
        case .toggleMic: .toggleMic
        case .playPause: .playPause
        case .nextTrack: .nextTrack
        case .previousTrack: .previousTrack
        case .shell: .shell(payload)
        case .open: .open(payload)
        }
    }

    var title: String {
        switch self {
        case .none: "— Нічого"
        case .toggleMute: "🔇 Вимкнути звук"
        case .toggleMic: "🎙️ Вимк. мікрофон"
        case .playPause: "⏯️ Play / Pause"
        case .nextTrack: "⏭️ Наступний трек"
        case .previousTrack: "⏮️ Попередній трек"
        case .shell: "💻 Shell-команда…"
        case .open: "🔗 Відкрити апку/URL…"
        }
    }
}

extension Action {
    var payload: String {
        switch self {
        case .shell(let s), .open(let s): s
        default: ""
        }
    }
}
