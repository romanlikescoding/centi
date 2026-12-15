import AppKit

private final class GridWindow: NSWindow {
    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
}

private final class GridView: NSView {
    override var isFlipped: Bool { true }
    override var acceptsFirstResponder: Bool { false }
    override func hitTest(_ point: NSPoint) -> NSView? { nil }
    override func viewDidChangeBackingProperties() {
        super.viewDidChangeBackingProperties()
        needsDisplay = true
    }

    override func draw(_ dirtyRect: NSRect) {
        let size = bounds.size
        let g = gridLines(size: size)
        let halo = NSColor.black.withAlphaComponent(0.25)
        let line = NSColor.white.withAlphaComponent(0.75)

        let scale = window?.backingScaleFactor ?? NSScreen.main?.backingScaleFactor ?? 1

        func stroke(_ from: CGPoint, _ to: CGPoint, dashed: Bool) {
            for (color, width) in [(halo, CGFloat(3)), (line, CGFloat(1))] {
                var a = from, b = to
                if from.x == to.x { // vertical: snap x
                    a.x = snapLineCenter(from.x, lineWidth: width, scale: scale); b.x = a.x
                } else { // horizontal: snap y
                    a.y = snapLineCenter(from.y, lineWidth: width, scale: scale); b.y = a.y
                }
                let path = NSBezierPath()
                path.move(to: a)
                path.line(to: b)
                path.lineWidth = width
                if dashed { path.setLineDash([6, 4], count: 2, phase: 0) }
                color.setStroke()
                path.stroke()
            }
        }

        stroke(CGPoint(x: g.center.x, y: 0), CGPoint(x: g.center.x, y: size.height), dashed: false)
        stroke(CGPoint(x: 0, y: g.center.y), CGPoint(x: size.width, y: g.center.y), dashed: false)
        for x in g.quarterXs { stroke(CGPoint(x: x, y: 0), CGPoint(x: x, y: size.height), dashed: true) }
        for y in g.quarterYs { stroke(CGPoint(x: 0, y: y), CGPoint(x: size.width, y: y), dashed: true) }

        func dot(_ r: CGFloat, _ color: NSColor) {
            color.setFill()
            let cx = snapLineCenter(g.center.x, lineWidth: 2 * r, scale: scale)
            let cy = snapLineCenter(g.center.y, lineWidth: 2 * r, scale: scale)
            NSBezierPath(ovalIn: NSRect(x: cx - r, y: cy - r, width: 2 * r, height: 2 * r)).fill()
        }
        dot(4, halo)
        dot(3, line)
    }
}

@MainActor
final class GridOverlay {
    private var windows: [NSWindow] = []

    var isVisible: Bool = false {
        didSet {
            guard isVisible != oldValue else { return }
            rebuild()
        }
    }

    init() {
        NotificationCenter.default.addObserver(
            forName: NSApplication.didChangeScreenParametersNotification, object: nil, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { if self?.isVisible == true { self?.rebuild() } }
        }
    }

    private func rebuild() {
        for w in windows { w.orderOut(nil); w.close() }
        windows = []
        guard isVisible else { return }
        for screen in NSScreen.screens {
            let w = GridWindow(contentRect: screen.visibleFrame, styleMask: .borderless, backing: .buffered, defer: false)
            w.isReleasedWhenClosed = false
            w.isOpaque = false
            w.backgroundColor = .clear
            w.hasShadow = false
            w.ignoresMouseEvents = true
            w.canHide = false  // stays up when centi hides itself after closing Settings
            w.level = .statusBar
            w.collectionBehavior = [.canJoinAllSpaces, .stationary, .fullScreenAuxiliary, .ignoresCycle]
            w.contentView = GridView(frame: NSRect(origin: .zero, size: screen.visibleFrame.size))
            w.setFrame(screen.visibleFrame, display: false)
            w.orderFrontRegardless()
            windows.append(w)
        }
    }
}
