import SwiftUI

/// Головне вікно: шапка з вкладками і вміст.
struct MainView: View {
    @Bindable var model: AppModel
    @AppStorage("tab") private var tab = 0

    var body: some View {
        VStack(spacing: 0) {
            PillPicker(options: [(0, "Налаштування"), (1, "Живі дані")], selection: $tab)
                .frame(maxWidth: .infinity)
                .frame(height: 52)
                .background(LinearGradient(colors: [Theme.top, Theme.header], startPoint: .top, endPoint: .bottom))
                .overlay(alignment: .bottom) { Rectangle().fill(Color(hex: 0x0F3A2E)).frame(height: 1) }
            if tab == 0 {
                SettingsView(model: model)
            } else {
                LiveView(model: model)
            }
        }
        .background(Theme.panel)
        .ignoresSafeArea()
        .preferredColorScheme(.dark)
        .tint(Theme.green)
        .fontDesign(.rounded)
        .onChange(of: model.settings) { model.saveSettings() }
    }
}
