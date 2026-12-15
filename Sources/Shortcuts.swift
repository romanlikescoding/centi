enum Action: Hashable {
    case place(Placement)
    case toggleGrid
}

/// All shortcuts use ⌃⌥. keyCode is a Carbon virtual key code.
struct Shortcut {
    let keyCode: UInt32
    let keyEquivalent: String
}

// NSLeftArrowFunctionKey / NSRightArrowFunctionKey as literal scalars, so this file needs no AppKit.
private let leftArrow = "\u{F702}"
private let rightArrow = "\u{F703}"

let shortcutTable: [Action: Shortcut] = [
    .place(.center): Shortcut(keyCode: 8, keyEquivalent: "c"),
    .place(.leftHalf): Shortcut(keyCode: 123, keyEquivalent: leftArrow),
    .place(.rightHalf): Shortcut(keyCode: 124, keyEquivalent: rightArrow),
    .place(.topLeft): Shortcut(keyCode: 32, keyEquivalent: "u"),
    .place(.topRight): Shortcut(keyCode: 34, keyEquivalent: "i"),
    .place(.bottomLeft): Shortcut(keyCode: 38, keyEquivalent: "j"),
    .place(.bottomRight): Shortcut(keyCode: 40, keyEquivalent: "k"),
    .place(.maximize): Shortcut(keyCode: 36, keyEquivalent: "\r"),
    .toggleGrid: Shortcut(keyCode: 5, keyEquivalent: "g"),
]
