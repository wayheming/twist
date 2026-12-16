import SwiftUI

/// Число з `digits` знаками без «−0» (округлення + 0.0: у IEEE −0.0 + 0.0 = +0.0).
func formatNumber(_ value: Double, digits: Int) -> String {
    let p = pow(10, Double(digits))
    return String(format: "%.\(digits)f", (value * p).rounded() / p + 0.0)
}

/// Сегментований перемикач-«таблетка» у стилі Żappki.
struct PillPicker<T: Hashable>: View {
    let options: [(value: T, label: String)]
    @Binding var selection: T
    var highlight: T? = nil   // додаткова підсвітка (напр. поточна поза капсули)

    var body: some View {
        HStack(spacing: 2) {
            ForEach(options.indices, id: \.self) { i in
                let option = options[i]
                let selected = option.value == selection
                Text(option.label)
                    .font(.system(size: 12, weight: .semibold))
                    .lineLimit(1)
                    .padding(.horizontal, 11)
                    .padding(.vertical, 5)
                    .background(selected ? Theme.green : .clear, in: Capsule())
                    .overlay(Capsule().stroke(Theme.bright, lineWidth: option.value == highlight && !selected ? 1.5 : 0))
                    .foregroundStyle(selected ? .white : Theme.text2)
                    .contentShape(Capsule())
                    .onTapGesture { selection = option.value }
            }
        }
        .padding(3)
        .background(Theme.field, in: Capsule())
    }
}

/// Слайдер зі значенням праворуч.
struct SliderValue: View {
    @Binding var value: Double
    let range: ClosedRange<Double>
    let step: Double
    let unit: String

    var body: some View {
        HStack(spacing: 10) {
            Slider(value: Binding(get: { value }, set: { value = ($0 / step).rounded() * step }), in: range)
                .tint(Theme.green)
                .frame(width: 110)
            Text("\(Int(value))\(unit)")
                .font(.system(size: 12, weight: .bold))
                .monospacedDigit()
                .foregroundStyle(Theme.bright)
                .frame(width: 54, alignment: .trailing)
        }
    }
}

/// Двостороння шкала −range…+range з підписами.
struct LiveMeter: View {
    let value: Double
    let range: Double
    let unit: String
    var digits = 0

    var body: some View {
        VStack(spacing: 4) {
            GeometryReader { geo in
                let half = geo.size.width / 2
                let v = max(-1, min(1, value / range))
                ZStack(alignment: .leading) {
                    Capsule().fill(Theme.field)
                    Capsule()
                        .fill(LinearGradient(colors: [Theme.green2, Theme.bright], startPoint: .leading, endPoint: .trailing))
                        .frame(width: max(3, abs(v) * half))
                        .offset(x: v < 0 ? half + v * half : half)
                }
            }
            .frame(height: 8)
            HStack {
                Text("−\(Int(range))\(unit)")
                Spacer()
                Text(formatNumber(value, digits: digits) + unit).foregroundStyle(Theme.text2)
                Spacer()
                Text("+\(Int(range))\(unit)")
            }
            .font(.system(size: 11))
            .monospacedDigit()
            .foregroundStyle(Theme.muted)
        }
    }
}

/// Чип-статус.
struct Chip: View {
    let text: String
    var dot: Color? = nil

    var body: some View {
        HStack(spacing: 8) {
            if let dot {
                Circle().fill(dot).frame(width: 8, height: 8).shadow(color: dot, radius: 4)
            }
            Text(text).font(.system(size: 12, weight: .semibold))
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 7)
        .background(.black.opacity(0.35), in: Capsule())
        .overlay(Capsule().stroke(.white.opacity(0.08)))
    }
}

/// Великий круглий індикатор кнопки капсули.
struct CapsuleButtonIndicator: View {
    let pressed: Bool
    var size: CGFloat = 60

    var body: some View {
        Circle()
            .fill(pressed ? Theme.green : .clear)
            .overlay(Circle().stroke(pressed ? Theme.bright : Color(hex: 0x2F3431), lineWidth: 3))
            .overlay(Text(pressed ? "НАТИСН." : "відпущ.")
                .font(.system(size: 10, weight: .bold))
                .foregroundStyle(pressed ? .white : Theme.muted))
            .shadow(color: pressed ? Theme.bright.opacity(0.6) : .clear, radius: 11)
            .frame(width: size, height: size)
    }
}

/// Рядок налаштування: підпис ліворуч, контрол праворуч.
struct SettingRow<Control: View>: View {
    let label: String
    @ViewBuilder let control: Control

    var body: some View {
        HStack {
            Text(label).font(.system(size: 13)).foregroundStyle(Theme.text2)
            Spacer(minLength: 10)
            control
        }
    }
}

/// Перемальовування живих даних ~20 Гц (кадри йдуть 52 Гц, але їх не спостерігаємо напряму).
struct LiveTick<Content: View>: View {
    @ViewBuilder let content: () -> Content

    var body: some View {
        TimelineView(.periodic(from: .now, by: 0.05)) { _ in content() }
    }
}
