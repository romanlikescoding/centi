// Draws centi's app icon (concept A: a window centered on the alignment grid)
// and writes a .iconset folder. Usage: make-icon <output.iconset>
import CoreGraphics
import Foundation
import ImageIO

func rgb(_ hex: UInt32, _ alpha: CGFloat = 1) -> CGColor {
    CGColor(red: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255, alpha: alpha)
}

func roundedRect(_ r: CGRect, _ radius: CGFloat) -> CGPath {
    CGPath(roundedRect: r, cornerWidth: radius, cornerHeight: radius, transform: nil)
}

func verticalGradient(_ ctx: CGContext, _ top: CGColor, _ bottom: CGColor, _ r: CGRect) {
    let g = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB), colors: [top, bottom] as CFArray, locations: [0, 1])!
    ctx.drawLinearGradient(g, start: CGPoint(x: r.midX, y: r.minY), end: CGPoint(x: r.midX, y: r.maxY), options: [])
}

/// Draws the icon in a 1024×1024 design space with a top-left origin (y down).
func drawIcon(_ ctx: CGContext) {
    let tile = CGRect(x: 100, y: 100, width: 824, height: 824)
    let tilePath = roundedRect(tile, 185)

    // Tile with a soft drop shadow, like other macOS icons.
    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: 10), blur: 28, color: rgb(0x000000, 0.35))
    ctx.addPath(tilePath); ctx.setFillColor(rgb(0x151A26)); ctx.fillPath()
    ctx.restoreGState()
    ctx.saveGState()
    ctx.addPath(tilePath); ctx.clip()
    verticalGradient(ctx, rgb(0x2B3348), rgb(0x151A26), tile)

    // Center crosshair and dashed quarter lines (the grid centi draws).
    ctx.setLineCap(.butt)
    ctx.setStrokeColor(rgb(0xFFFFFF, 0.28)); ctx.setLineWidth(10)
    ctx.strokeLineSegments(between: [CGPoint(x: 512, y: 150), CGPoint(x: 512, y: 874),
                                     CGPoint(x: 150, y: 512), CGPoint(x: 874, y: 512)])
    ctx.setStrokeColor(rgb(0xFFD24A, 0.45)); ctx.setLineWidth(8); ctx.setLineDash(phase: 0, lengths: [26, 18])
    for q: CGFloat in [331, 693] {
        ctx.strokeLineSegments(between: [CGPoint(x: q, y: 150), CGPoint(x: q, y: 874),
                                         CGPoint(x: 150, y: q), CGPoint(x: 874, y: q)])
    }
    ctx.setLineDash(phase: 0, lengths: [])

    // The window, centered exactly on the crosshair.
    let win = CGRect(x: 300, y: 350, width: 424, height: 324)
    let winPath = roundedRect(win, 34)
    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: 8), blur: 24, color: rgb(0x000000, 0.45))
    ctx.addPath(winPath); ctx.setFillColor(rgb(0xFFFFFF)); ctx.fillPath()
    ctx.restoreGState()
    ctx.saveGState()
    ctx.addPath(winPath); ctx.clip()
    verticalGradient(ctx, rgb(0xFFFFFF), rgb(0xE8ECF5), win)
    ctx.setFillColor(rgb(0xDFE4EF)); ctx.fill(CGRect(x: win.minX, y: win.minY, width: win.width, height: 58))
    ctx.restoreGState()
    for (x, color) in [(338.0, 0xFF5F57), (372.0, 0xFEBC2E), (406.0, 0x28C840)] as [(CGFloat, UInt32)] {
        ctx.setFillColor(rgb(color)); ctx.fillEllipse(in: CGRect(x: x - 11, y: 368, width: 22, height: 22))
    }

    // Yellow dot on the exact center of the tile, where the crosshair crosses.
    ctx.setFillColor(rgb(0xFFD24A)); ctx.fillEllipse(in: CGRect(x: 512 - 16, y: 512 - 16, width: 32, height: 32))
    ctx.restoreGState()
}

func writePNG(pixels: Int, to url: URL) {
    let ctx = CGContext(data: nil, width: pixels, height: pixels, bitsPerComponent: 8, bytesPerRow: 0,
                        space: CGColorSpace(name: CGColorSpace.sRGB)!,
                        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    let s = CGFloat(pixels) / 1024
    ctx.translateBy(x: 0, y: CGFloat(pixels)); ctx.scaleBy(x: s, y: -s)  // design space is y-down
    drawIcon(ctx)
    let dest = CGImageDestinationCreateWithURL(url as CFURL, "public.png" as CFString, 1, nil)!
    CGImageDestinationAddImage(dest, ctx.makeImage()!, nil)
    guard CGImageDestinationFinalize(dest) else { fatalError("could not write \(url.path)") }
}

guard CommandLine.arguments.count == 2 else {
    FileHandle.standardError.write("usage: make-icon <output.iconset>\n".data(using: .utf8)!)
    exit(2)
}
let out = URL(fileURLWithPath: CommandLine.arguments[1])
try FileManager.default.createDirectory(at: out, withIntermediateDirectories: true)
for base in [16, 32, 128, 256, 512] {
    writePNG(pixels: base, to: out.appendingPathComponent("icon_\(base)x\(base).png"))
    writePNG(pixels: base * 2, to: out.appendingPathComponent("icon_\(base)x\(base)@2x.png"))
}
