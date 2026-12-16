@preconcurrency import CoreBluetooth
import TwistCore

/// BLE-зв'язок із капсулою: скан → підключення → notify TX → START → потік байтів.
/// Після розриву сам сканує знову. Колбеки — на головному потоці (queue: nil).
@MainActor
final class TrikiLink: NSObject {
    enum State: Equatable {
        case bluetoothOff, searching
        case connecting(String)
        case connected(String)
    }

    var onState: (State) -> Void = { _ in }
    var onBytes: (Data) -> Void = { _ in }
    var onBattery: (Int) -> Void = { _ in }
    var onFirmware: (String) -> Void = { _ in }
    var onRSSI: (Int) -> Void = { _ in }

    private var central: CBCentralManager?
    private var peripheral: CBPeripheral?
    private var rx: CBCharacteristic?
    private var rssiTimer: Timer?

    private static let tx = CBUUID(string: TrikiProtocol.tx)
    private static let rxUUID = CBUUID(string: TrikiProtocol.rx)
    private static let battery = CBUUID(string: "2A19")
    private static let firmware = CBUUID(string: "2A26")

    func start() {
        central = CBCentralManager(delegate: self, queue: nil)
    }

    func disconnect() {
        if let central, let peripheral { central.cancelPeripheralConnection(peripheral) }
    }

    private func scan() {
        onState(.searching)
        central?.scanForPeripherals(withServices: nil)
    }

    private func reset() {
        rssiTimer?.invalidate()
        rssiTimer = nil
        peripheral = nil
        rx = nil
    }
}

extension TrikiLink: @preconcurrency CBCentralManagerDelegate {
    func centralManagerDidUpdateState(_ central: CBCentralManager) {
        if central.state == .poweredOn { scan() } else { reset(); onState(.bluetoothOff) }
    }

    func centralManager(_ central: CBCentralManager, didDiscover p: CBPeripheral,
                        advertisementData ad: [String: Any], rssi: NSNumber) {
        let name = (ad[CBAdvertisementDataLocalNameKey] as? String) ?? p.name ?? ""
        guard peripheral == nil, name.lowercased().hasPrefix("triki") else { return }
        central.stopScan()
        peripheral = p
        p.delegate = self
        onRSSI(rssi.intValue)
        onState(.connecting(name))
        central.connect(p)
    }

    func centralManager(_ central: CBCentralManager, didConnect p: CBPeripheral) {
        onState(.connected(p.name ?? "Triki"))
        p.discoverServices(nil)
        rssiTimer = Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { [weak p] _ in p?.readRSSI() }
    }

    func centralManager(_ central: CBCentralManager, didFailToConnect p: CBPeripheral, error: Error?) {
        reset()
        scan()
    }

    func centralManager(_ central: CBCentralManager, didDisconnectPeripheral p: CBPeripheral, error: Error?) {
        reset()
        scan()
    }
}

extension TrikiLink: @preconcurrency CBPeripheralDelegate {
    func peripheral(_ p: CBPeripheral, didDiscoverServices error: Error?) {
        for service in p.services ?? [] { p.discoverCharacteristics(nil, for: service) }
    }

    func peripheral(_ p: CBPeripheral, didDiscoverCharacteristicsFor service: CBService, error: Error?) {
        for ch in service.characteristics ?? [] {
            switch ch.uuid {
            case Self.tx: p.setNotifyValue(true, for: ch)
            case Self.rxUUID: rx = ch
            case Self.battery, Self.firmware: p.readValue(for: ch)
            default: break
            }
        }
    }

    func peripheral(_ p: CBPeripheral, didUpdateNotificationStateFor ch: CBCharacteristic, error: Error?) {
        guard ch.uuid == Self.tx, ch.isNotifying, let rx else { return }
        p.writeValue(Data(TrikiProtocol.start), for: rx, type: .withoutResponse)
    }

    func peripheral(_ p: CBPeripheral, didUpdateValueFor ch: CBCharacteristic, error: Error?) {
        guard let value = ch.value else { return }
        switch ch.uuid {
        case Self.tx: onBytes(value)
        case Self.battery: onBattery(Int(value.first ?? 0))
        case Self.firmware: onFirmware(String(decoding: value, as: UTF8.self))
        default: break
        }
    }

    func peripheral(_ p: CBPeripheral, didReadRSSI RSSI: NSNumber, error: Error?) {
        if error == nil { onRSSI(RSSI.intValue) }
    }
}
