import AppKit
import SwiftUI

/// Попап-індикатор (як системний OSD гучності): на екрані під мишкою, не забирає фокус,
/// пропускає кліки, зникає сам. Повторний показ оновлює вміст і продовжує час.
@MainActor
final class HUD {
    static let shared = HUD()

    private let state = HUDState()
    private var hideTask: Task<Void, Never>?
    private var visible = false
    private lazy var panel: NSPanel = {
        let panel = NSPanel(contentRect: NSRect(x: 0, y: 0, width: 340, height: 220),
                            styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: true)
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.level = .statusBar
        panel.ignoresMouseEvents = true
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
        panel.contentView = hosting
        return panel
    }()
    private lazy var hosting = NSHostingView(rootView: HUDView(state: state))

    func show(_ feedback: Feedback) {
        state.feedback = feedback
        panel.setContentSize(hosting.fittingSize)  // вікно під вміст (зі смужкою рівня вище), тінь не обрізається
        place()
        // Власний прапорець, а не alphaValue: під час анімації альфа проміжна, і кожне оновлення
        // (20 Гц) раніше скидало її в 0 і починало появу знову — попап блимав.
        if !visible {
            visible = true
            if !panel.isVisible { panel.alphaValue = 0 }  // якщо ще зникає — продовжуємо з поточної альфи
            panel.orderFrontRegardless()
            NSAnimationContext.runAnimationGroup { $0.duration = 0.12; panel.animator().alphaValue = 1 }
        }
        hideTask?.cancel()
        hideTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(1.3))
            guard !Task.isCancelled, let self else { return }
            visible = false
            NSAnimationContext.runAnimationGroup({ $0.duration = 0.3; self.panel.animator().alphaValue = 0 },
                                                 completionHandler: { [weak self] in
                                                     MainActor.assumeIsolated {
                                                         guard let self, !self.visible else { return }
                                                         self.panel.orderOut(nil)
                                                     }
                                                 })
        }
    }

    /// Знизу по центру екрана, де курсор.
    private func place() {
        guard let screen = Screens.screenUnderMouse else { return }
        let size = panel.frame.size
        let frame = screen.visibleFrame
        panel.setFrameOrigin(NSPoint(x: frame.midX - size.width / 2, y: frame.minY + frame.height * 0.12 - 40))
    }
}

@MainActor @Observable
private final class HUDState {
    var feedback = Feedback(symbol: "circle", text: "")
}

private struct HUDView: View {
    let state: HUDState

    var body: some View {
        let feedback = state.feedback
        VStack(spacing: 10) {
            Image(systemName: feedback.symbol)
                .font(.system(size: 38, weight: .semibold))
                .foregroundStyle(feedback.warning ? Theme.yellow : .white)
                .contentTransition(.symbolEffect(.replace))
            Text(feedback.text)
                .font(.system(size: 15, weight: .bold))
                .multilineTextAlignment(.center)
                .lineLimit(2)
            if let level = feedback.level {
                HStack(spacing: 8) {
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule().fill(.white.opacity(0.15))
                            Capsule()
                                .fill(LinearGradient(colors: [Theme.green2, Theme.bright], startPoint: .leading, endPoint: .trailing))
                                .frame(width: max(6, geo.size.width * level))
                        }
                    }
                    .frame(height: 7)
                    Text("\(Int((level * 100).rounded()))%")
                        .font(.system(size: 12, weight: .bold)).monospacedDigit()
                        .frame(width: 38, alignment: .trailing)
                }
            }
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 22)
        .padding(.vertical, 18)
        .frame(width: 260)
        .background(
            RoundedRectangle(cornerRadius: 24)
                .fill(LinearGradient(colors: [Theme.top.opacity(0.97), Theme.bottom.opacity(0.97)], startPoint: .top, endPoint: .bottom))
                .overlay(RoundedRectangle(cornerRadius: 24).stroke(Theme.green.opacity(0.6), lineWidth: 1))
        )
        .shadow(color: .black.opacity(0.35), radius: 18, y: 10)
        .padding(40)  // запас під тінь — інакше її обрізає край вікна
        .fontDesign(.rounded)
        .environment(\.colorScheme, .dark)
    }
}
