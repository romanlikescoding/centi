import AppKit

/// centi's menu bar icon: four faint corner panes with one window centered on top.
/// A template image, so macOS tints it for light and dark menu bars.
func makeStatusIcon() -> NSImage {
    let image = NSImage(size: NSSize(width: 18, height: 18), flipped: false) { _ in
        // The four corner panes, dimmed so the centered window stands out.
        NSColor.black.withAlphaComponent(0.55).setStroke()
        for origin in [NSPoint(x: 2, y: 2), NSPoint(x: 10, y: 2), NSPoint(x: 2, y: 10), NSPoint(x: 10, y: 10)] {
            let pane = NSBezierPath(roundedRect: NSRect(origin: origin, size: NSSize(width: 6, height: 6)), xRadius: 1.2, yRadius: 1.2)
            pane.lineWidth = 1.2
            pane.stroke()
        }
        // The centered window.
        NSColor.black.setFill()
        NSBezierPath(roundedRect: NSRect(x: 5.5, y: 5.5, width: 7, height: 7), xRadius: 1.5, yRadius: 1.5).fill()
        return true
    }
    image.isTemplate = true
    image.accessibilityDescription = "centi"
    return image
}
