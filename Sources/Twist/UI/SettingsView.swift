import SwiftUI

/// Вкладка «Налаштування»: ліворуч капсула, праворуч картки Gyro, Accel і Кнопки.
struct SettingsView: View {
    @Bindable var model: AppModel

    var body: some View {
        HStack(spacing: 0) {
            HeroView(model: model).frame(width: 360)
            ScrollView {
                VStack(spacing: 14) {
                    HStack(alignment: .top, spacing: 14) {
                        AnalogCard(source: .gyro, config: $model.settings.gyro, model: model)
                        AnalogCard(source: .accel, config: $model.settings.accel, model: model)
                    }
                    ButtonCard(bindings: $model.settings.button, model: model)
                }
                .padding(18)
            }
        }
    }
}
