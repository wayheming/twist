import CoreGraphics

/// Програмне затемнення через гамму екрана — для моніторів без DDC/CI.
/// Лише затемнює відносно апаратної яскравості; macOS сама відновлює гамму, коли Twist завершується.
/// ponytail: Night Shift / зміна режиму екрана можуть скинути гамму — тоді рівень повернеться до 100%.
enum SoftwareDimming {
    static let floor = 0.15   // нижче — екран майже чорний
    private static var levels: [CGDirectDisplayID: Double] = [:]

    static func level(_ display: CGDirectDisplayID) -> Double { levels[display] ?? 1 }

    static func set(_ value: Double, display: CGDirectDisplayID) {
        let v = min(max(value, floor), 1)
        levels[display] = v
        let f = Float(v)
        CGSetDisplayTransferByFormula(display, 0, f, 1, 0, f, 1, 0, f, 1)
    }
}
