import Charts
import SwiftUI
import TwistCore

/// Вкладка «Живі дані»: графіки gyro/accel, числа, кнопка, стан зв'язку, журнал, запис CSV.
struct LiveView: View {
    let model: AppModel

    var body: some View {
        HStack(spacing: 14) {
            LiveTick {
                let samples = model.buffer.samples
                VStack(spacing: 14) {
                    AxisChart(title: "🌀 Gyro, °/с", samples: samples, pick: \.gyro, range: 500,
                              colors: [Theme.bright, .white, Theme.yellow], digits: 0)
                    AxisChart(title: "📐 Accel, g", samples: samples, pick: \.accel, range: 2,
                              colors: [Theme.bright, .white, Theme.orange], digits: 2)
                }
            }
            VStack(spacing: 14) {
                LiveTick { numbers }
                LiveTick { connection }
                events
                recordButton
            }
            .frame(width: 300)
        }
        .padding(18)
    }

    private var numbers: some View {
        let frame = model.last
        let peaks = model.buffer.peaks(since: AppModel.now - 2)
        return VStack(spacing: 12) {
            Grid(horizontalSpacing: 10, verticalSpacing: 10) {
                GridRow {
                    Number(label: "|gyro|, °/с", value: formatNumber(frame.gyroMagnitude, digits: 0))
                    Number(label: "|accel|, g (спокій 1)", value: formatNumber(frame.accelMagnitude, digits: 2))
                }
                GridRow {
                    Number(label: "пік gyro, 2 с", value: formatNumber(peaks.gyro, digits: 0))
                    Number(label: "пік accel, 2 с", value: formatNumber(peaks.accel, digits: 2))
                }
            }
            HStack(spacing: 14) {
                CapsuleButtonIndicator(pressed: frame.button)
                VStack(alignment: .leading) {
                    Text("Кнопка").font(.system(size: 14, weight: .bold))
                    Text("натискань: \(model.presses)").font(.system(size: 12)).foregroundStyle(Theme.muted)
                    Text("поза: " + (model.pose.map { "\($0.emoji) \($0.title)" } ?? "під кутом"))
                        .font(.system(size: 12)).foregroundStyle(Theme.muted)
                }
                Spacer()
            }
        }
        .card()
    }

    private var connection: some View {
        VStack(spacing: 0) {
            Stat(label: "Частота", value: "\(model.rate) Гц")
            Stat(label: "RSSI", value: model.rssi.map { "\($0) dBm" } ?? "—")
            Stat(label: "Батарея", value: model.battery.map { "\($0)%" } ?? "—")
            Stat(label: "Firmware", value: model.firmware ?? "—")
            Stat(label: "Підключено", value: uptime, last: true)
        }
        .card()
    }

    private var uptime: String {
        guard let start = model.connectedAt else { return "—" }
        let s = Int(Date.now.timeIntervalSince(start))
        return String(format: "%02d:%02d", s / 60, s % 60)
    }

    private var events: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                ForEach(Array(model.events.enumerated()), id: \.offset) { _, line in
                    Text(line)
                        .font(.system(size: 11, design: .monospaced))
                        .foregroundStyle(Theme.text2)
                        .padding(.vertical, 3)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    Divider().overlay(Color(hex: 0x222222))
                }
            }
        }
        .frame(maxHeight: .infinity)
        .card()
    }

    private var recordButton: some View {
        Button {
            model.toggleRecording()
        } label: {
            Text(model.isRecording ? "■ Зупинити запис" : "● Запис у CSV")
                .font(.system(size: 14, weight: .heavy))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
                .background(model.isRecording ? Color(hex: 0xC0392B) : Theme.green, in: Capsule())
                .foregroundStyle(.white)
        }
        .buttonStyle(.plain)
    }
}

/// Графік трьох осей за останні ~8 с.
private struct AxisChart: View {
    let title: String
    let samples: [Sample]
    let pick: KeyPath<ImuFrame, SIMD3<Double>>
    let range: Double
    let colors: [Color]
    let digits: Int

    private static let names = ["X", "Y", "Z"]

    var body: some View {
        // ponytail: кожна друга точка — 210 на вісь замість 420, графіку вистачає
        let points = stride(from: 0, to: samples.count, by: 2).map { samples[$0].frame[keyPath: pick] }
        let current = samples.last?.frame[keyPath: pick] ?? .zero
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(title).font(.system(size: 13, weight: .bold))
                Spacer()
                ForEach(0..<3, id: \.self) { axis in
                    HStack(spacing: 4) {
                        Text(Self.names[axis])
                        Text(formatNumber(current[axis], digits: digits)).monospacedDigit()
                            .frame(width: 48, alignment: .leading)
                    }
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(colors[axis])
                }
            }
            Chart {
                RuleMark(y: .value("0", 0)).foregroundStyle(Color(hex: 0x3D4440))
                ForEach(0..<3, id: \.self) { axis in
                    ForEach(points.indices, id: \.self) { i in
                        LineMark(x: .value("t", i), y: .value("v", min(max(points[i][axis], -range), range)))
                            .foregroundStyle(by: .value("axis", Self.names[axis]))
                            .lineStyle(StrokeStyle(lineWidth: 2))
                    }
                }
            }
            .chartForegroundStyleScale(domain: Self.names, range: colors)
            .chartYScale(domain: -range...range)
            .padding(.top, 6)
            .chartXScale(domain: 0...210)
            .chartXAxis(.hidden)
            .chartLegend(.hidden)
            .chartYAxis {
                AxisMarks(position: .leading, values: .automatic(desiredCount: 5)) {
                    AxisGridLine().foregroundStyle(Theme.line)
                    AxisValueLabel().foregroundStyle(Theme.muted)
                }
            }
        }
        .frame(maxHeight: .infinity)
        .card()
    }
}

private struct Number: View {
    let label: String
    let value: String

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label).font(.system(size: 11)).foregroundStyle(Theme.muted).lineLimit(1)
            Text(value).font(.system(size: 22, weight: .heavy)).monospacedDigit()
        }
        .padding(.horizontal, 12).padding(.vertical, 10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.cell, in: RoundedRectangle(cornerRadius: 14))
    }
}

private struct Stat: View {
    let label: String
    let value: String
    var last = false

    var body: some View {
        HStack {
            Text(label)
            Spacer()
            Text(value).bold().monospacedDigit()
        }
        .font(.system(size: 13))
        .padding(.vertical, 5)
        .overlay(alignment: .bottom) {
            if !last { Rectangle().fill(Theme.line).frame(height: 1) }
        }
    }
}
