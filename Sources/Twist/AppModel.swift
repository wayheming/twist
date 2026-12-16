import Foundation
import Observation
import os
import TwistCore

/// Склеює все: BLE → парсер → буфер/кнопка/мапери → дії. Головний потік.
/// Дані кадрів (`last`, `buffer`) не спостерігаються напряму — UI читає їх через TimelineView ~20 Гц,
/// щоб не перемальовувати вікно 52 рази на секунду.
@MainActor @Observable
final class AppModel {
    var settings: Settings
    private(set) var linkState: TrikiLink.State = .searching
    private(set) var battery: Int?
    private(set) var firmware: String?
    private(set) var rssi: Int?
    private(set) var connectedAt: Date?
    private(set) var presses = 0
    private(set) var events: [String] = []
    private(set) var isRecording = false

    @ObservationIgnored private(set) var last = ImuFrame.rest
    @ObservationIgnored private(set) var buffer = SampleBuffer(capacity: 420)  // ~8 с при 52 Гц

    @ObservationIgnored private let store: SettingsStore
    @ObservationIgnored private let link = TrikiLink()
    @ObservationIgnored private var parser = FrameParser()
    @ObservationIgnored private var classifier = ButtonClassifier()

    init() {
        let store = SettingsStore(url: SettingsStore.defaultURL)
        self.store = store
        self.settings = store.load()
        link.onState = { [weak self] in self?.handle(state: $0) }
        link.onBytes = { [weak self] in self?.handle(bytes: $0) }
        link.onBattery = { [weak self] in self?.battery = $0 }
        link.onFirmware = { [weak self] in self?.firmware = $0 }
        link.onRSSI = { [weak self] in self?.rssi = $0 }
        link.start()
    }

    static var now: Double { ProcessInfo.processInfo.systemUptime }

    var rate: Int { buffer.rate(now: Self.now) }

    var statusLine: String {
        switch linkState {
        case .bluetoothOff: "Bluetooth вимкнено або немає дозволу"
        case .searching: "Шукаю Triki… (натисни кнопку на капсулі)"
        case .connecting(let name): "Підключаюсь до \(name)…"
        case .connected(let name): "\(name) · 🔋 \(battery.map { "\($0)%" } ?? "…") · \(rate) Гц"
        }
    }

    var isConnected: Bool { if case .connected = linkState { true } else { false } }

    func saveSettings() {
        do { try store.save(settings) } catch { log("⚠️ налаштування не збережено: \(error.localizedDescription)") }
    }

    func disconnect() { link.disconnect() }

    @ObservationIgnored private let logger = Logger(subsystem: "pl.local.twist", category: "events")

    func log(_ text: String) {
        logger.notice("\(text, privacy: .public)")
        events.insert("\(Date.now.formatted(date: .omitted, time: .standard))  \(text)", at: 0)
        if events.count > 50 { events.removeLast() }
    }

    private func handle(state: TrikiLink.State) {
        linkState = state
        logger.notice("стан: \(String(describing: state), privacy: .public)")
        switch state {
        case .connected(let name):
            connectedAt = .now
            log("підключено до \(name)")
        case .searching, .bluetoothOff:
            if connectedAt != nil { log("з'єднання втрачено") }
            connectedAt = nil
            battery = nil
            parser = FrameParser()
        case .connecting: break
        }
    }

    private func handle(bytes: Data) {
        let now = Self.now
        for frame in parser.feed(bytes) { process(frame, now: now) }
    }

    @ObservationIgnored private var lastRateLog = 0.0

    private func process(_ frame: ImuFrame, now: Double) {
        if frame.button && !last.button {
            presses += 1
            log("кнопка ↓")
        }
        if now - lastRateLog > 5 {
            lastRateLog = now
            logger.info("потік: \(self.rate) Гц, |a| = \(frame.accelMagnitude, format: .fixed(precision: 2)) g")
        }
        last = frame
        buffer.append(Sample(t: now, frame: frame))
        _ = classifier.update(pressed: frame.button, now: now)
    }
}
