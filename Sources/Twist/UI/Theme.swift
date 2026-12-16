import SwiftUI

extension Color {
    init(hex: UInt32) {
        self.init(red: Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255)
    }
}

/// Палітра Żabka (семпли зі скріншота Żappki) — усі кольори тут.
enum Theme {
    static let green = Color(hex: 0x09873A)
    static let green2 = Color(hex: 0x1F804D)
    static let bright = Color(hex: 0x3BE37A)
    static let top = Color(hex: 0x0E392F)
    static let bottom = Color(hex: 0x071F17)
    static let header = Color(hex: 0x0B2E25)
    static let panel = Color(hex: 0x161817)
    static let card = Color(hex: 0x1E2120)
    static let cell = Color(hex: 0x232725)
    static let field = Color(hex: 0x262A28)
    static let line = Color(hex: 0x2A2E2C)
    static let muted = Color(hex: 0x9BA59F)
    static let text2 = Color(hex: 0xCFD6D2)
    static let yellow = Color(hex: 0xF5C542)
    static let orange = Color(hex: 0xFF8A3D)

    static let hero = RadialGradient(colors: [green2, top, bottom],
                                     center: UnitPoint(x: 0.5, y: 0.38), startRadius: 0, endRadius: 440)
}

private struct CardStyle: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 18))
            .overlay(RoundedRectangle(cornerRadius: 18).stroke(Theme.line))
    }
}

extension View {
    func card() -> some View { modifier(CardStyle()) }
}
