import SwiftUI

@main
struct TwistApp: App {
    @State private var model = AppModel()

    var body: some Scene {
        MenuBarExtra {
            MenuContent(model: model)
        } label: {
            MenuBarLabel(model: model)
        }

        Window("Twist", id: "main") {
            MainView(model: model)
                .frame(width: 1080, height: 760)
        }
        .windowStyle(.hiddenTitleBar)
        .defaultLaunchBehavior(.presented)
        .windowResizability(.contentSize)
    }
}
