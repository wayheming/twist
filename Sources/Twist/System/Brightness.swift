import CoreGraphics
import Darwin

/// Яскравість екрана: вбудований — приватний DisplayServices, зовнішні — DDC/CI, без DDC — програмне затемнення.
/// ponytail: DisplayServices і DDC — приватні API; можуть зламатися з оновленням macOS.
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

    static func get(display: CGDirectDisplayID) -> Double? {
        if CGDisplayIsBuiltin(display) != 0 {
            var value: Float = 0
            guard let getFn, getFn(display, &value) == 0 else { return nil }
            return Double(value)
        }
        guard let v = DDC.read(.brightness, display: display), v.max > 0 else {
            return SoftwareDimming.level(display)
        }
        return Double(v.cur) / Double(v.max)
    }

    /// Монітор без DDC/CI — яскравість лише програмним затемненням.
    static func isSoftware(_ display: CGDirectDisplayID) -> Bool {
        CGDisplayIsBuiltin(display) == 0 && DDC.read(.brightness, display: display) == nil
    }

    @discardableResult
    static func set(_ value: Double, display: CGDirectDisplayID) -> Bool {
        let value = min(max(value, 0), 1)
        if CGDisplayIsBuiltin(display) != 0 {
            return setFn?(display, Float(value)) == 0
        }
        guard let v = DDC.read(.brightness, display: display), v.max > 0 else {
            SoftwareDimming.set(value, display: display)
            return true
        }
        DDC.write(.brightness, value: Int((value * Double(v.max)).rounded()), display: display)
        return true
    }
}
