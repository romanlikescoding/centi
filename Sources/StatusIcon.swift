import AppKit

/// centi's menu bar icon: a lowercase "c" with a dot exactly in its center.
/// A template image, so macOS tints it for light and dark menu bars.
func makeStatusIcon() -> NSImage {
    let image = NSImage(size: NSSize(width: 18, height: 18), flipped: false) { _ in
        NSColor.black.set()
        let c = NSBezierPath()
        // Opening faces right: the arc runs from 39.5° round the left side to -39.5°.
        c.appendArc(withCenter: NSPoint(x: 9, y: 9), radius: 4.6, startAngle: 39.5, endAngle: 320.5)
        c.lineWidth = 1.8
        c.lineCapStyle = .round
        c.stroke()
        NSBezierPath(ovalIn: NSRect(x: 9 - 1.3, y: 9 - 1.3, width: 2.6, height: 2.6)).fill()
        return true
    }
    image.isTemplate = true
    image.accessibilityDescription = "centi"
    return image
}
