/// Поза капсули за напрямком гравітації. Разом із патерном кнопки дає «кілька кнопок» з однієї.
/// ponytail: відповідність осей сторонам корпусу (лого/лівий бік…) — припущення; UI показує позу наживо,
/// уточнити назви після перевірки на капсулі.
public enum Pose: String, Codable, CaseIterable, Sendable {
    case faceUp, faceDown, left, right, forward, back

    /// Домінантна вісь має бути > `threshold` g, інакше поза невизначена (капсула під кутом).
    public static func detect(_ accel: SIMD3<Double>, threshold: Double = 0.7) -> Pose? {
        let a = [accel.x, accel.y, accel.z]
        guard let i = a.indices.max(by: { abs(a[$0]) < abs(a[$1]) }), abs(a[i]) > threshold else { return nil }
        switch (i, a[i] > 0) {
        case (0, false): return .left
        case (0, true): return .right
        case (1, true): return .forward
        case (1, false): return .back
        case (_, true): return .faceUp
        default: return .faceDown
        }
    }
}
