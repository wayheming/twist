import SwiftUI

/// Ліва панель: лого Twist, фото капсули на зеленому градієнті, статус підключення.
struct HeroView: View {
    let model: AppModel

    var body: some View {
        ZStack {
            Theme.hero
            sparkles
            LiveTick {
                VStack(spacing: 0) {
                    if let wordmark = Brand.wordmark {
                        Image(nsImage: wordmark).resizable().scaledToFit().frame(width: 150)
                            .shadow(color: .black.opacity(0.45), radius: 7, y: 6)
                            .padding(.bottom, 14)
                    } else {
                        Text("twist").font(.system(size: 44, weight: .black)).padding(.bottom, 14)
                    }
                    photo
                        .rotationEffect(.degrees(model.isConnected ? model.last.tilt(.x) * 0.6 : 0))
                    Ellipse()
                        .fill(RadialGradient(colors: [Color(hex: 0x0C2A20), Color(hex: 0x05140F)], center: .center, startRadius: 0, endRadius: 110))
                        .frame(width: 220, height: 34)
                        .shadow(color: Theme.green2.opacity(0.35), radius: 15)
                        .padding(.top, -6)
                    status.padding(.top, 22)
                }
            }
        }
    }

    @ViewBuilder private var photo: some View {
        if let photo = Brand.photo {
            Image(nsImage: photo).resizable().scaledToFit().frame(width: 290)
                .shadow(color: .black.opacity(0.6), radius: 15, y: 18)
        } else {
            Image(systemName: "circle.hexagongrid.circle.fill")
                .font(.system(size: 160)).foregroundStyle(.white.opacity(0.85)).frame(height: 220)
        }
    }

    private var status: some View {
        VStack(spacing: 10) {
            switch model.linkState {
            case .connected(let name): Chip(text: name, dot: Theme.bright)
            case .connecting(let name): Chip(text: "Підключаюсь до \(name)…", dot: Theme.yellow)
            case .searching: Chip(text: "Шукаю Triki — натисни кнопку", dot: Theme.yellow)
            case .bluetoothOff: Chip(text: "Bluetooth вимкнено", dot: Theme.orange)
            }
            if model.isConnected {
                HStack(spacing: 8) {
                    Chip(text: "🔋 \(model.battery.map { "\($0)%" } ?? "…")")
                    Chip(text: "\(model.rate) Гц")
                    Chip(text: "RSSI \(model.rssi.map(String.init) ?? "…")")
                }
            }
        }
    }

    private var sparkles: some View {
        GeometryReader { geo in
            ForEach([(0.12, 0.1, 16.0), (0.88, 0.2, 16.0), (0.18, 0.72, 11.0)], id: \.0) { x, y, size in
                Text("✦").font(.system(size: size)).foregroundStyle(Color(hex: 0xBFF5D4).opacity(0.8))
                    .position(x: geo.size.width * x, y: geo.size.height * y)
            }
        }
    }
}
