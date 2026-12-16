import CoreGraphics
import Darwin

/// Яскравість вбудованого екрана через приватний DisplayServices.
/// ponytail: приватний API — може зламатися з оновленням macOS; зовнішні монітори (DDC) не підтримуються.
enum Brightness {
    private typealias GetFn = @convention(c) (CGDirectDisplayID, UnsafeMutablePointer<Float>) -> Int32
    private typealias SetFn = @convention(c) (CGDirectDisplayID, Float) -> Int32

    private static let handle = dlopen("/System/Library/PrivateFrameworks/DisplayServices.framework/DisplayServices", RTLD_LAZY)
    private static let getFn: GetFn? = symbol("DisplayServicesGetBrightness")
    private static let setFn: SetFn? = symbol("DisplayServicesSetBrightness")

    private static func symbol<T>(_ name: String) -> T? {
        guard let handle, let sym = dlsym(handle, name) else { return nil }
        return unsafeBitCast(sym, to: T.self)
    }

    private static var display: CGDirectDisplayID {
        var ids = [CGDirectDisplayID](repeating: 0, count: 8)
        var count: UInt32 = 0
        CGGetOnlineDisplayList(8, &ids, &count)
        return ids.prefix(Int(count)).first { CGDisplayIsBuiltin($0) != 0 } ?? CGMainDisplayID()
    }

    static func get() -> Double? {
        var value: Float = 0
        guard let getFn, getFn(display, &value) == 0 else { return nil }
        return Double(value)
    }

    @discardableResult
    static func set(_ value: Double) -> Bool {
        setFn?(display, Float(min(max(value, 0), 1))) == 0
    }
}
