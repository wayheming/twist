import SwiftUI
import TwistCore

/// Картка «Кнопки»: поза капсули × патерн натискання → дія.
/// «Будь-яка» — загальні біндинги; для поз можна перевизначити, решта успадковується.
struct ButtonCard: View {
    @Binding var bindings: ButtonBindings
    let model: AppModel
    @State private var pose: Pose? = nil   // nil = «Будь-яка»

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 8) {
                        Text("🔘").font(.system(size: 18))
                        Text("Кнопки").font(.system(size: 16, weight: .bold))
                    }
                    Text("Поза капсули × патерн натискання = окрема кнопка. Утримання з рухом — керування gyro/accel.")
                        .font(.system(size: 12)).foregroundStyle(Theme.muted)
                }
                Spacer()
                LiveTick {
                    HStack(spacing: 12) {
                        Text("зараз: " + (model.pose.map { "\($0.emoji) \($0.title)" } ?? "під кутом"))
                            .font(.system(size: 12, weight: .semibold)).foregroundStyle(Theme.text2)
                        CapsuleButtonIndicator(pressed: model.last.button, size: 52)
                    }
                }
            }

            LiveTick {
                PillPicker(options: [(nil, "Будь-яка")] + Pose.allCases.map { (Optional($0), "\($0.emoji) \($0.short)") },
                           selection: $pose, highlight: model.pose)
            }

            LazyVGrid(columns: [GridItem(.adaptive(minimum: 190), spacing: 12)], spacing: 12) {
                ForEach(ButtonEvent.allCases, id: \.self) { event in
                    VStack(alignment: .leading, spacing: 8) {
                        HStack(spacing: 6) {
                            Text(event.emoji).font(.system(size: 18))
                            Text(event.title).font(.system(size: 12)).foregroundStyle(Theme.muted)
                        }
                        if let pose {
                            ActionPicker(action: Binding(get: { bindings[pose, event] }, set: { bindings[pose, event] = $0 }),
                                         inherited: bindings[event])
                        } else {
                            ActionPicker(action: Binding(get: { bindings[event] }, set: { bindings[event] = $0 ?? .none }),
                                         inherited: nil)
                        }
                    }
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Theme.cell, in: RoundedRectangle(cornerRadius: 14))
                }
            }
        }
        .card()
    }
}

/// Вибір дії. `inherited != nil` — є пункт «як у Будь-якій» (значення nil).
struct ActionPicker: View {
    @Binding var action: Action?
    let inherited: Action?

    private enum Choice: Hashable { case inherit, kind(ActionKind) }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Picker("", selection: choice) {
                if let inherited {
                    Text("↩︎ Як «Будь-яка»: \(ActionKind(inherited).title)").tag(Choice.inherit)
                    Divider()
                }
                ForEach(ActionKind.allCases) { Text($0.title).tag(Choice.kind($0)) }
            }
            .labelsHidden()
            switch action {
            case .shell: TextField("команда, напр. say привіт", text: payload).textFieldStyle(.roundedBorder)
            case .open: TextField("URL або /Applications/….app", text: payload).textFieldStyle(.roundedBorder)
            default: EmptyView()
            }
        }
    }

    private var choice: Binding<Choice> {
        Binding(
            get: { action.map { .kind(ActionKind($0)) } ?? .inherit },
            set: { new in
                switch new {
                case .inherit: action = nil
                case .kind(let kind): action = kind.make(payload: action?.payload ?? "")
                }
            })
    }

    private var payload: Binding<String> {
        Binding(get: { action?.payload ?? "" },
                set: { text in action = action.map { ActionKind($0).make(payload: text) } })
    }
}
