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
            Text(model.statusLine)  // тимчасово; вікно налаштувань — Task 8
                .padding(40)
        }
        .windowResizability(.contentSize)
    }
}
