import AppKit
import ApplicationServices

@MainActor
enum WindowMover {
    /// Moves the frontmost app's focused window. Beeps and returns false when there is nothing usable to move.
    @discardableResult
    static func apply(_ p: Placement) -> Bool {
        guard AXIsProcessTrusted(),
              let pid = targetPID(frontmost: NSWorkspace.shared.frontmostApplication?.processIdentifier,
                                  own: ProcessInfo.processInfo.processIdentifier)
        else { return fail() }

        let app = AXUIElementCreateApplication(pid)
        AXUIElementSetMessagingTimeout(app, 1.0) // a hung app must not freeze centi
        var focused: CFTypeRef?
        guard AXUIElementCopyAttributeValue(app, kAXFocusedWindowAttribute as CFString, &focused) == .success,
              let focused, CFGetTypeID(focused) == AXUIElementGetTypeID()
        else { return fail() }
        let window = focused as! AXUIElement
        AXUIElementSetMessagingTimeout(window, 1.0)

        var fs: CFTypeRef?
        if AXUIElementCopyAttributeValue(window, "AXFullScreen" as CFString, &fs) == .success,
           (fs as? Bool) == true { return fail() }

        guard let pos = readPoint(window, kAXPositionAttribute), let size = readSize(window, kAXSizeAttribute)
        else { return fail() }

        let screens = NSScreen.screens
        guard !screens.isEmpty else { return fail() }
        let primaryHeight = screens[0].frame.height
        let frames = screens.map { axRect(cocoa: $0.frame, primaryHeight: primaryHeight) }
        let visibles = screens.map { axRect(cocoa: $0.visibleFrame, primaryHeight: primaryHeight) }
        let current = CGRect(origin: pos, size: size)
        guard let idx = screenIndex(for: current, screens: frames) else { return fail() }
        let visible = visibles[idx]

        let target = targetFrame(p, window: current, visible: visible)
        write(window, size: target.size)
        guard write(window, position: target.origin) == .success else { return fail() }
        write(window, size: target.size)
        if let actual = readSize(window, kAXSizeAttribute), actual != target.size {
            _ = write(window, position: anchoredFrame(p, size: actual, visible: visible).origin)
        }
        return true
    }

    private static func fail() -> Bool {
        NSSound.beep()
        return false
    }

    private static func readPoint(_ el: AXUIElement, _ attr: String) -> CGPoint? {
        var v: CFTypeRef?
        var pt = CGPoint.zero
        guard AXUIElementCopyAttributeValue(el, attr as CFString, &v) == .success, let v,
              CFGetTypeID(v) == AXValueGetTypeID(),
              AXValueGetValue(v as! AXValue, .cgPoint, &pt) else { return nil }
        return pt
    }

    private static func readSize(_ el: AXUIElement, _ attr: String) -> CGSize? {
        var v: CFTypeRef?
        var sz = CGSize.zero
        guard AXUIElementCopyAttributeValue(el, attr as CFString, &v) == .success, let v,
              CFGetTypeID(v) == AXValueGetTypeID(),
              AXValueGetValue(v as! AXValue, .cgSize, &sz) else { return nil }
        return sz
    }

    @discardableResult
    private static func write(_ el: AXUIElement, size: CGSize) -> AXError {
        var s = size
        guard let v = AXValueCreate(.cgSize, &s) else { return .failure }
        return AXUIElementSetAttributeValue(el, kAXSizeAttribute as CFString, v)
    }

    @discardableResult
    private static func write(_ el: AXUIElement, position: CGPoint) -> AXError {
        var pt = position
        guard let v = AXValueCreate(.cgPoint, &pt) else { return .failure }
        return AXUIElementSetAttributeValue(el, kAXPositionAttribute as CFString, v)
    }
}
