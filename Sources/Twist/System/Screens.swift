import AppKit

/// Екрани: під мишкою і за назвою.
enum Screens {
    /// Екран, на якому зараз курсор.
    static var screenUnderMouse: NSScreen? {
        let point = NSEvent.mouseLocation
        return NSScreen.screens.first { NSMouseInRect(point, $0.frame, false) } ?? NSScreen.main
    }

    static var underMouse: CGDirectDisplayID {
        screenUnderMouse.map(id) ?? CGMainDisplayID()
    }

    /// Екран, чия назва збігається (напр. аудіовихід «DELL S3225QC» = монітор із динаміками).
    static func display(named name: String) -> CGDirectDisplayID? {
        NSScreen.screens.first { $0.localizedName == name }.map(id)
    }

    /// Усі зовнішні екрани.
    static var external: [CGDirectDisplayID] {
        NSScreen.screens.map(id).filter { CGDisplayIsBuiltin($0) == 0 }
    }

    private static func id(_ screen: NSScreen) -> CGDirectDisplayID {
        (screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber)?.uint32Value ?? CGMainDisplayID()
    }
}
