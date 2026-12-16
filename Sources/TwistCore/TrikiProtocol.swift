/// Константи протоколу капсули Triki (RE: TrikiScope/TrikiEmu, перевірено на живій капсулі).
public enum TrikiProtocol {
    public static let serviceNUS = "6E400001-B5A3-F393-E0A9-E50E24DCCA9E"
    public static let rx = "6E400002-B5A3-F393-E0A9-E50E24DCCA9E"   // запис команд
    public static let tx = "6E400003-B5A3-F393-E0A9-E50E24DCCA9E"   // notify: потік IMU

    /// START: ±16 g, ±2000 °/с, 52 Гц.
    public static let start: [UInt8] = [0x20, 0x10, 0x00, 0xD0, 0x07, 0x34, 0x00, 0x03]
    public static let stop: [UInt8] = [0x20, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00]

    public static let odr = 52.0
    public static let gyroLSB = 1000.0 / 70.0   // LSB на °/с
    public static let accelLSB = 2048.0         // LSB на g
}
