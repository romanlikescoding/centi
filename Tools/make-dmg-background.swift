// Draws the DMG window background: the icon's navy gradient, its alignment grid,
// and an arrow from centi (left) to Applications (right).
// Usage: make-dmg-background <out.png> <scale>   (640×400 points; layout must match Tools/dmg-settings.py)
import AppKit

func rgb(_ hex: UInt32, _ alpha: CGFloat = 1) -> NSColor {
    NSColor(srgbRed: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255, alpha: alpha)
}

let (w, h): (CGFloat, CGFloat) = (640, 400)
let appX: CGFloat = 160, appsX: CGFloat = 480, iconY: CGFloat = 190  // icon centers on the quarter lines, y from the top

func draw() {
    // Same gradient as the icon tile.
    NSGradient(starting: rgb(0x2B3348), ending: rgb(0x151A26))!.draw(in: NSRect(x: 0, y: 0, width: w, height: h), angle: 90)

    // Faint version of centi's grid: dashed quarter lines.
    let grid = NSBezierPath()
    for x in [w / 4, w * 3 / 4] { grid.move(to: NSPoint(x: x, y: 0)); grid.line(to: NSPoint(x: x, y: h)) }
    for y in [h / 4, h * 3 / 4] { grid.move(to: NSPoint(x: 0, y: y)); grid.line(to: NSPoint(x: w, y: y)) }
    grid.lineWidth = 1; grid.setLineDash([6, 5], count: 2, phase: 0)
    rgb(0xFFD24A, 0.10).setStroke(); grid.stroke()

    // Arrow between the two icons.
    let (x0, x1) = (appX + 78, appsX - 78)
    let shaft = NSBezierPath()
    shaft.move(to: NSPoint(x: x0, y: iconY)); shaft.line(to: NSPoint(x: x1 - 14, y: iconY))
    shaft.lineWidth = 5; shaft.lineCapStyle = .round
    rgb(0xFFD24A).setStroke(); shaft.stroke()
    let head = NSBezierPath()
    head.move(to: NSPoint(x: x1, y: iconY))
    head.line(to: NSPoint(x: x1 - 20, y: iconY - 13)); head.line(to: NSPoint(x: x1 - 20, y: iconY + 13)); head.close()
    head.lineJoinStyle = .round; head.lineWidth = 3
    rgb(0xFFD24A).setFill(); head.fill(); rgb(0xFFD24A).setStroke(); head.stroke()

    func text(_ s: String, size: CGFloat, weight: NSFont.Weight, color: NSColor, y: CGFloat) {
        let style = NSMutableParagraphStyle(); style.alignment = .center
        let attrs: [NSAttributedString.Key: Any] = [.font: NSFont.systemFont(ofSize: size, weight: weight),
                                                    .foregroundColor: color, .paragraphStyle: style]
        (s as NSString).draw(in: NSRect(x: 0, y: y, width: w, height: size * 1.5), withAttributes: attrs)
    }
    text("Drag centi into Applications", size: 22, weight: .semibold, color: rgb(0xFFFFFF, 0.92), y: 52)
    text("Then open centi and allow Accessibility access when asked.", size: 13, weight: .regular,
         color: rgb(0xFFFFFF, 0.55), y: 338)
}

let args = CommandLine.arguments
guard args.count == 3, let scale = Double(args[2]) else { fatalError("usage: make-dmg-background <out.png> <scale>") }
let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(w * scale), pixelsHigh: Int(h * scale),
                           bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                           colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
rep.size = NSSize(width: w, height: h)
NSGraphicsContext.saveGraphicsState()
let ctx = NSGraphicsContext(bitmapImageRep: rep)!
NSGraphicsContext.current = NSGraphicsContext(cgContext: ctx.cgContext, flipped: true)
ctx.cgContext.translateBy(x: 0, y: h); ctx.cgContext.scaleBy(x: 1, y: -1)  // y-down, so layout matches Finder
draw()
NSGraphicsContext.restoreGraphicsState()
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: args[1]))
