import CoreGraphics

enum Placement: CaseIterable {
    case center, leftHalf, rightHalf, topLeft, topRight, bottomLeft, bottomRight, maximize
}

/// Size the window should have. Center keeps the current size (clamped to the visible area);
/// halves and corners use floor for the left/top side and the remainder for the right/bottom side.
func desiredSize(_ p: Placement, current: CGSize, visible: CGRect) -> CGSize {
    let lw = floor(visible.width / 2), rw = visible.width - lw
    let th = floor(visible.height / 2), bh = visible.height - th
    switch p {
    case .center: return CGSize(width: min(current.width, visible.width), height: min(current.height, visible.height))
    case .maximize: return visible.size
    case .leftHalf: return CGSize(width: lw, height: visible.height)
    case .rightHalf: return CGSize(width: rw, height: visible.height)
    case .topLeft: return CGSize(width: lw, height: th)
    case .topRight: return CGSize(width: rw, height: th)
    case .bottomLeft: return CGSize(width: lw, height: bh)
    case .bottomRight: return CGSize(width: rw, height: bh)
    }
}

/// Places `size` flush to the placement's edges, or centered (floor) for `.center`.
func anchoredFrame(_ p: Placement, size: CGSize, visible: CGRect) -> CGRect {
    let left = visible.minX, right = visible.maxX - size.width
    let top = visible.minY, bottom = visible.maxY - size.height
    let cx = visible.minX + floor((visible.width - size.width) / 2)
    let cy = visible.minY + floor((visible.height - size.height) / 2)
    let origin: CGPoint
    switch p {
    case .center: origin = CGPoint(x: cx, y: cy)
    case .maximize: origin = CGPoint(x: left, y: top)
    case .leftHalf: origin = CGPoint(x: left, y: top)
    case .rightHalf: origin = CGPoint(x: right, y: top)
    case .topLeft: origin = CGPoint(x: left, y: top)
    case .topRight: origin = CGPoint(x: right, y: top)
    case .bottomLeft: origin = CGPoint(x: left, y: bottom)
    case .bottomRight: origin = CGPoint(x: right, y: bottom)
    }
    return CGRect(origin: origin, size: size)
}

func targetFrame(_ p: Placement, window: CGRect, visible: CGRect) -> CGRect {
    anchoredFrame(p, size: desiredSize(p, current: window.size, visible: visible), visible: visible)
}

/// Flips y between Cocoa (origin bottom-left of primary) and AX (origin top-left of primary). Its own inverse.
func axRect(cocoa: CGRect, primaryHeight: CGFloat) -> CGRect {
    CGRect(x: cocoa.minX, y: primaryHeight - cocoa.maxY, width: cocoa.width, height: cocoa.height)
}

/// Index of the screen (AX frames) with the largest overlap with `window`, or nil if none overlaps.
func screenIndex(for window: CGRect, screens: [CGRect]) -> Int? {
    var best: Int?
    var bestArea: CGFloat = 0
    for (i, s) in screens.enumerated() {
        let r = s.intersection(window)
        guard !r.isNull else { continue }
        let area = r.width * r.height
        if area > bestArea { best = i; bestArea = area }
    }
    return best
}

/// Snaps a line's center to the device pixel grid: pixel center when width*scale is odd, pixel boundary when even.
func snapLineCenter(_ v: CGFloat, lineWidth: CGFloat, scale: CGFloat) -> CGFloat {
    let n = (lineWidth * scale).rounded()
    if Int(n) % 2 == 0 { return (v * scale).rounded() / scale }
    return ((v * scale).rounded(.down) + 0.5) / scale
}

struct GridLines: Equatable {
    var center: CGPoint
    var quarterXs: [CGFloat]
    var quarterYs: [CGFloat]
}

/// Local coordinates inside the overlay view: center and the quarter lines at 1/4 and 3/4.
func gridLines(size: CGSize) -> GridLines {
    GridLines(center: CGPoint(x: size.width / 2, y: size.height / 2),
              quarterXs: [size.width / 4, size.width * 3 / 4],
              quarterYs: [size.height / 4, size.height * 3 / 4])
}

/// The pid whose focused window should move: nil when nothing is frontmost or centi itself is.
func targetPID(frontmost: pid_t?, own: pid_t) -> pid_t? {
    guard let frontmost, frontmost != own else { return nil }
    return frontmost
}
