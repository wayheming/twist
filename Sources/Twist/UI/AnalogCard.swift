import SwiftUI
import TwistCore

/// Картка аналогового керування: джерело (обертання/нахил), ціль, вісь, діапазон, мертва зона,
/// згладжування, інверсія, активація, жива шкала.
struct AnalogCard: View {
    let slot: AnalogSource   // джерело за замовчуванням для цієї картки (старі налаштування)
    @Binding var config: AnalogConfig
    let model: AppModel

    private var source: AnalogSource { config.source ?? slot }
    private var isGyro: Bool { source == .gyro }

    /// При зміні джерела діапазон і мертва зона повертаються до типових — одиниці в них різні (°/с vs °).
    private var sourceBinding: Binding<AnalogSource> {
        Binding(get: { source }, set: { new in
            guard new != source else { return }
            config.source = new
            (config.fullRange, config.deadzone) = AnalogConfig.defaults(for: new)
        })
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Text(isGyro ? "🌀" : "📐").font(.system(size: 18))
                Text(isGyro ? "Обертання" : "Нахил").font(.system(size: 16, weight: .bold))
                Text(isGyro ? "gyro" : "accel")
                    .font(.system(size: 11, weight: .bold))
                    .padding(.horizontal, 8).padding(.vertical, 2)
                    .background(Theme.green.opacity(0.18), in: Capsule())
                    .foregroundStyle(Color(hex: 0x5FE08F))
            }
            Text(isGyro ? "Крутиш капсулу як ручку — рахується лише зміна, з будь-якого положення"
                        : "Нахил капсули — як положення повзунка (до ±90° від початку)")
                .font(.system(size: 12)).foregroundStyle(Theme.muted)
                .padding(.bottom, 2)

            SettingRow(label: "Джерело") {
                PillPicker(options: [(.gyro, "🌀 Обертання"), (.accel, "📐 Нахил")], selection: sourceBinding)
            }
            SettingRow(label: "Керує") {
                Picker("", selection: $config.target) {
                    ForEach(AnalogTarget.allCases, id: \.self) { Text($0.title).tag($0) }
                }
                .labelsHidden().frame(width: 160)
            }
            SettingRow(label: "Вісь") {
                PillPicker(options: Axis.allCases.map { ($0, $0.title) }, selection: $config.axis)
            }
            SettingRow(label: "Повний діапазон") {
                SliderValue(value: $config.fullRange, range: isGyro ? 45...720 : 10...90, step: 5, unit: "°")
            }
            SettingRow(label: "Мертва зона") {
                SliderValue(value: $config.deadzone, range: isGyro ? 0...60 : 0...15, step: 1, unit: isGyro ? " °/с" : "°")
            }
            SettingRow(label: "Згладжування") {
                SliderValue(value: Binding(get: { config.smoothing * 100 }, set: { config.smoothing = $0 / 100 }),
                            range: 0...100, step: 5, unit: "%")
            }
            SettingRow(label: "Інверсія") {
                Toggle("", isOn: $config.invert).toggleStyle(.switch).tint(Theme.green).labelsHidden()
            }
            SettingRow(label: "Активно") {
                PillPicker(options: [(.whileButtonHeld, "З кнопкою"), (.always, "Завжди")], selection: $config.activation)
            }
            LiveTick {
                let frame = model.last
                if isGyro {
                    LiveMeter(value: frame.gyro[config.axis.rawValue], range: 500, unit: " °/с")
                } else {
                    LiveMeter(value: frame.tilt(config.axis), range: 90, unit: "°")
                }
            }
            .padding(.top, 4)
        }
        .card()
    }
}
