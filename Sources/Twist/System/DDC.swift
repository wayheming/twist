import CoreGraphics
import Foundation
import IOKit

// Приватний IOAVService (Apple Silicon) — DDC/CI до зовнішніх моніторів.
@_silgen_name("IOAVServiceCreateWithService")
private func IOAVServiceCreateWithService(_ allocator: CFAllocator?, _ service: io_service_t) -> Unmanaged<CFTypeRef>?
@_silgen_name("IOAVServiceReadI2C")
private func IOAVServiceReadI2C(_ service: CFTypeRef, _ chip: UInt32, _ offset: UInt32,
                                _ buffer: UnsafeMutableRawPointer, _ length: UInt32) -> IOReturn
@_silgen_name("IOAVServiceWriteI2C")
private func IOAVServiceWriteI2C(_ service: CFTypeRef, _ chip: UInt32, _ address: UInt32,
                                 _ buffer: UnsafeMutableRawPointer, _ length: UInt32) -> IOReturn

/// DDC/CI: яскравість, гучність і mute зовнішніх моніторів.
/// Екран → DDC-сервіс: ProductID/серійник екрана → фреймбуфер `dispextN` → `dispextN:dcpav-service`.
/// Записи — у фоновій черзі, «останнє значення перемагає» (монітор приймає ~20 команд/с).
enum DDC {
    enum VCP: UInt8 {
        case brightness = 0x10, volume = 0x62, mute = 0x8D
    }

    typealias Value = (cur: Int, max: Int)

    private static let queue = DispatchQueue(label: "pl.local.twist.ddc")
    private static let lock = NSLock()
    private static var services: [CGDirectDisplayID: CFTypeRef] = [:]
    private static var cache: [String: Value] = [:]
    private static var pending: [String: (display: CGDirectDisplayID, vcp: VCP, value: Int)] = [:]
    private static var draining = false
    private static var failedAt: [String: Date] = [:]   // монітор не відповів — не смикати його хвилину

    /// Поточне значення. Без `fresh` — з кешу (значення, які ми самі писали), інакше запит до монітора (~50–150 мс).
    static func read(_ vcp: VCP, display: CGDirectDisplayID, fresh: Bool = false) -> Value? {
        let key = "\(display).\(vcp.rawValue)"
        if !fresh, let cached = lock.withLock({ cache[key] }) { return cached }
        if let failed = lock.withLock({ failedAt[key] }), Date.now.timeIntervalSince(failed) < 60 { return nil }
        guard let av = service(for: display),
              let value = queue.sync(execute: { readVCP(av, vcp.rawValue) }) else {
            lock.withLock { failedAt[key] = .now }
            return nil
        }
        lock.withLock { cache[key] = value; failedAt[key] = nil }
        return value
    }

    /// Прочитати значення у фоні заздалегідь, щоб перше зачеплення не чекало DDC (~0.1–0.5 с).
    static func prefetch(_ vcp: VCP, display: CGDirectDisplayID) {
        let key = "\(display).\(vcp.rawValue)"
        queue.async {
            guard let av = service(for: display) else { return }
            if let value = readVCP(av, vcp.rawValue) {
                lock.withLock { cache[key] = value; failedAt[key] = nil }
            } else {
                lock.withLock { failedAt[key] = .now }
            }
        }
    }

    static func write(_ vcp: VCP, value: Int, display: CGDirectDisplayID) {
        let key = "\(display).\(vcp.rawValue)"
        lock.withLock {
            if let c = cache[key] { cache[key] = (value, c.max) }
            pending[key] = (display, vcp, value)
            guard !draining else { return }
            draining = true
            queue.async { drain() }
        }
    }

    private static func drain() {
        while let job = lock.withLock({ () -> (display: CGDirectDisplayID, vcp: VCP, value: Int)? in
            guard let (key, job) = pending.first else {
                draining = false
                return nil
            }
            pending[key] = nil
            return job
        }) {
            if let av = service(for: job.display) { writeVCP(av, job.vcp.rawValue, job.value) }
            usleep(50_000)  // DDC/CI вимагає паузу між командами
        }
    }

    // MARK: - Екран → сервіс

    private static func service(for display: CGDirectDisplayID) -> CFTypeRef? {
        if let s = lock.withLock({ services[display] }) { return s }
        guard CGDisplayIsBuiltin(display) == 0,
              let token = framebufferToken(model: CGDisplayModelNumber(display), serial: CGDisplaySerialNumber(display)),
              let av = avService(token: token) else { return nil }
        lock.withLock { services[display] = av }
        return av
    }

    /// `dispext1` тощо — фреймбуфер із тим самим ProductID і серійником, що й екран.
    private static func framebufferToken(model: UInt32, serial: UInt32) -> String? {
        firstService("IOMobileFramebufferShim") { service, path in
            guard let attrs = IORegistryEntryCreateCFProperty(service, "DisplayAttributes" as CFString, kCFAllocatorDefault, 0)?
                    .takeRetainedValue() as? [String: Any],
                  let product = attrs["ProductAttributes"] as? [String: Any],
                  (product["ProductID"] as? NSNumber)?.uint32Value == model else { return nil }
            if serial != 0, let sn = product["SerialNumber"] as? NSNumber, sn.uint32Value != serial { return nil }
            return path.split(separator: "/").first { $0.hasPrefix("dispext") }
                .map { String($0.split(separator: "@")[0]) }
        }
    }

    private static func avService(token: String) -> CFTypeRef? {
        firstService("DCPAVServiceProxy") { service, path in
            guard path.contains("/\(token):dcpav") else { return nil }
            return IOAVServiceCreateWithService(kCFAllocatorDefault, service)?.takeRetainedValue()
        }
    }

    private static func firstService<T>(_ className: String, _ body: (io_service_t, String) -> T?) -> T? {
        var iterator = io_iterator_t()
        guard IOServiceGetMatchingServices(kIOMainPortDefault, IOServiceMatching(className), &iterator) == KERN_SUCCESS else { return nil }
        defer { IOObjectRelease(iterator) }
        while case let service = IOIteratorNext(iterator), service != 0 {
            var buffer = [CChar](repeating: 0, count: 1024)
            IORegistryEntryGetPath(service, kIOServicePlane, &buffer)
            if let result = body(service, String(cString: buffer)) { return result }  // знайдений сервіс тримає IOAVService
            IOObjectRelease(service)
        }
        return nil
    }

    // MARK: - Пакети DDC/CI (MCCS)

    private static func readVCP(_ av: CFTypeRef, _ code: UInt8) -> Value? {
        var request: [UInt8] = [0x82, 0x01, code, 0]
        request[3] = 0x6E ^ 0x51 ^ request[0] ^ request[1] ^ request[2]
        for _ in 0..<3 {
            guard IOAVServiceWriteI2C(av, 0x37, 0x51, &request, 4) == kIOReturnSuccess else {
                usleep(50_000)
                continue
            }
            usleep(50_000)
            var reply = [UInt8](repeating: 0, count: 12)
            // Відповідь: 6E 88 02 <result> <vcp> <type> <maxHi> <maxLo> <curHi> <curLo> <chk>
            if IOAVServiceReadI2C(av, 0x37, 0x51, &reply, 12) == kIOReturnSuccess,
               reply[1] == 0x88, reply[3] == 0, reply[4] == code {
                return (Int(reply[8]) << 8 | Int(reply[9]), Int(reply[6]) << 8 | Int(reply[7]))
            }
            usleep(50_000)
        }
        return nil
    }

    private static func writeVCP(_ av: CFTypeRef, _ code: UInt8, _ value: Int) {
        var packet: [UInt8] = [0x84, 0x03, code, UInt8((value >> 8) & 0xFF), UInt8(value & 0xFF), 0]
        packet[5] = 0x6E ^ 0x51 ^ packet[0] ^ packet[1] ^ packet[2] ^ packet[3] ^ packet[4]
        _ = IOAVServiceWriteI2C(av, 0x37, 0x51, &packet, 6)
    }
}
