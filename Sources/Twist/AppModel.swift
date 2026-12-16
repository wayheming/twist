import AppKit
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
    @ObservationIgnored private var gyroMapper = AnalogMapper(source: .gyro)
    @ObservationIgnored private var accelMapper = AnalogMapper(source: .accel)
    @ObservationIgnored private var pressPose: Pose?
    @ObservationIgnored private var pressStart = 0.0
    @ObservationIgnored private var csv: CSVWriter?
    @ObservationIgnored private var brightnessDisplay: [AnalogSource: CGDirectDisplayID] = [:]
    @ObservationIgnored private var warnedTargets: Set<AnalogTarget> = []
    @ObservationIgnored private var lastApplied: [AnalogTarget: (t: Double, v: Double)] = [:]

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
        // Значення моніторів — у кеш DDC заздалегідь (у фоні), щоб перші прокрутки не підвисали.
        for display in Screens.external { DDC.prefetch(.brightness, display: display) }
        if let speakers = Speakers.monitor { DDC.prefetch(.volume, display: speakers) }
        logger.notice("""
            система: вихід \(AudioDevice.outputName() ?? "?", privacy: .public), \
            гучність \(String(describing: Speakers.volume()), privacy: .public), \
            яскравість під мишкою \(String(describing: Brightness.get(display: Screens.underMouse)), privacy: .public), \
            mute мікрофона \(String(describing: AudioDevice.isMuted(input: true)), privacy: .public), \
            accessibility \(MediaKeys.isTrusted, privacy: .public)
            """)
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

    /// Запис потоку в CSV (Application Support/Twist/recordings); після зупинки показує файл у Finder.
    func toggleRecording() {
        if let csv {
            csv.close()
            self.csv = nil
            isRecording = false
            log("запис збережено: \(csv.url.lastPathComponent)")
            NSWorkspace.shared.activateFileViewerSelecting([csv.url])
            return
        }
        let name = "twist-\(Date.now.formatted(.iso8601.year().month().day().time(includingFractionalSeconds: false)))"
            .replacingOccurrences(of: ":", with: "-")
        let url = SettingsStore.defaultURL.deletingLastPathComponent()
            .appendingPathComponent("recordings/\(name).csv")
        do {
            csv = try CSVWriter(url: url)
            isRecording = true
            log("запис → \(url.lastPathComponent)")
        } catch {
            log("⚠️ запис не почався: \(error.localizedDescription)")
        }
    }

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

    /// Поточна поза капсули (для UI і біндів кнопки).
    var pose: Pose? { Pose.detect(last.accel) }

    private func process(_ frame: ImuFrame, now: Double) {
        let pressedNow = frame.button && !last.button
        if pressedNow {
            presses += 1
            pressPose = Pose.detect(frame.accel)  // поза в момент натискання
            pressStart = now
        }
        if !frame.button && last.button {
            logger.debug("відпущено: \(Int((now - self.pressStart) * 1000)) мс, поза \(String(describing: self.pressPose), privacy: .public)")
        }
        if now - lastRateLog > 5 {
            lastRateLog = now
            logger.info("потік: \(self.rate) Гц, |a| = \(frame.accelMagnitude, format: .fixed(precision: 2)) g")
        }
        last = frame
        let sample = Sample(t: now, frame: frame)
        buffer.append(sample)
        csv?.append(sample)

        let events = classifier.update(pressed: frame.button, now: now)
        guard settings.enabled else { return }

        let dt = 1 / TrikiProtocol.odr  // ponytail: номінальна частота; реальна 51–52 Гц
        drive(&gyroMapper, settings.gyro, other: settings.accel, frame, dt, now)
        drive(&accelMapper, settings.accel, other: settings.gyro, frame, dt, now)

        for event in events {
            let action = settings.button.resolve(event, pose: pressPose)
            guard action != .none else { continue }
            let feedback = ActionRunner.run(action)
            HUD.shared.show(feedback)
            log("\(event.title)\(pressPose.map { " · \($0.title)" } ?? "") → \(feedback.text)")
        }
    }

    private func drive(_ mapper: inout AnalogMapper, _ config: AnalogConfig, other: AnalogConfig,
                       _ frame: ImuFrame, _ dt: Double, _ now: Double) {
        // «З кнопкою»: аналог вмикається лише після clickMax утримання — швидкий клік (вимірно 100–230 мс)
        // не чіпає аналог, і тремтіння пальця при натисканні не гасить клік і не смикає значення.
        let held = frame.button && now - pressStart >= classifier.clickMax
        let active = ActivationRule.isActive(config, other: other, buttonDown: frame.button, heldPastClick: held)
        if config.target == .brightness {   // інший екран під мишкою — стартувати з його яскравості, а не з попереднього
            let display = Screens.underMouse
            if brightnessDisplay[mapper.source] != display {
                brightnessDisplay[mapper.source] = display
                mapper.reset()
            }
        }
        if !frame.button { warnedTargets.remove(config.target) }  // попередження — раз за утримання
        guard let value = mapper.update(frame: frame, dt: dt, active: active, config: config,
                                        current: { TargetIO.current(config.target) }) else { return }
        if held && config.activation == .whileButtonHeld { classifier.consume() }  // утримання з рухом — це не подія кнопки
        // ponytail: обмеження ~20 Гц і кроку 0.5% — системні виклики не на кожен кадр;
        // останнє дрібне значення може не застосуватись (різниця < 0.5%)
        if let last = lastApplied[config.target], now - last.t < 0.05 || abs(last.v - value) < 0.005 { return }
        lastApplied[config.target] = (now, value)
        if TargetIO.set(config.target, value) {
            HUD.shared.show(config.target == .brightness
                ? Feedback(symbol: "sun.max.fill",
                           text: "Яскравість · \(Screens.screenUnderMouse?.localizedName ?? "")"
                               + (Brightness.isSoftware(Screens.underMouse) ? " (програмно)" : ""),
                           level: Brightness.isSoftware(Screens.underMouse) ? max(value, SoftwareDimming.floor) : value)
                : Feedback(symbol: value == 0 ? "speaker.slash.fill" : value < 0.5 ? "speaker.wave.1.fill" : "speaker.wave.3.fill",
                           text: "Гучність", level: value))
        } else if warnedTargets.insert(config.target).inserted {
            let warning = Feedback.warn(config.target == .brightness
                ? "Яскравість цього екрана недоступна — увімкни DDC/CI в меню монітора"
                : "Гучність цього аудіовиходу недоступна")
            HUD.shared.show(warning)
            log("⚠️ \(warning.text)")
        }
    }
}
