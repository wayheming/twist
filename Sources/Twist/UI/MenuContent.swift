import AppKit
import SwiftUI

/// Випадне меню з іконки в menu bar.
struct MenuContent: View {
    @Bindable var model: AppModel
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        Text(model.statusLine)
        Divider()
        Toggle("Керування увімкнене", isOn: $model.settings.enabled)
            .onChange(of: model.settings.enabled) { model.saveSettings() }
        Button("Відкрити Twist…") {
            openWindow(id: "main")
            NSApp.activate()
        }
        .keyboardShortcut(",")
        if !MediaKeys.isTrusted {
            Button("Дозволити медіаклавіші (Accessibility)…") { MediaKeys.requestAccess() }
        }
        if model.isConnected {
            Button("Від'єднати") { model.disconnect() }
        }
        Divider()
        Button("Вийти") { NSApp.terminate(nil) }
            .keyboardShortcut("q")
    }
}

/// Template-іконка (кришечка зі стрілкою); macOS сама фарбує під тему.
struct MenuBarLabel: View {
    let model: AppModel

    var body: some View {
        if let icon = Brand.menubar {
            Image(nsImage: icon).opacity(model.isConnected ? 1 : 0.5)
        } else {
            Image(systemName: "arrow.clockwise.circle")
        }
    }
}
