/// Коли аналогове джерело активне в цьому кадрі.
/// «З кнопкою» — лише після утримання довше за клік. «Завжди» — завжди, але стоїть, поки кнопка затиснута,
/// якщо є інше джерело «з кнопкою» (щоб, крутячи одне з кнопкою, не смикати інше).
public enum ActivationRule {
    public static func isActive(_ config: AnalogConfig, other: AnalogConfig,
                                buttonDown: Bool, heldPastClick: Bool) -> Bool {
        switch config.activation {
        case .whileButtonHeld:
            return heldPastClick
        case .always:
            let otherUsesButton = other.activation == .whileButtonHeld && other.target != .none
            return !(buttonDown && otherUsesButton)
        }
    }
}
