import Foundation

enum Action: Hashable {
    case place(Placement)
    case toggleGrid
}

extension Action {
    /// Settings rows and menu items appear in this order.
    static let menuOrder: [Action] = [
        .place(.center), .place(.leftHalf), .place(.rightHalf), .place(.topLeft), .place(.topRight),
        .place(.bottomLeft), .place(.bottomRight), .place(.maximize), .toggleGrid,
    ]

    /// Stable key used when saving shortcuts. Never change these: saved settings depend on them.
    var id: String {
        switch self {
        case .place(.center): return "center"
        case .place(.leftHalf): return "leftHalf"
        case .place(.rightHalf): return "rightHalf"
        case .place(.topLeft): return "topLeft"
        case .place(.topRight): return "topRight"
        case .place(.bottomLeft): return "bottomLeft"
        case .place(.bottomRight): return "bottomRight"
        case .place(.maximize): return "maximize"
        case .toggleGrid: return "toggleGrid"
        }
    }

    init?(id: String) {
        guard let match = Action.menuOrder.first(where: { $0.id == id }) else { return nil }
        self = match
    }

    var title: String {
        switch self {
        case .place(.center): return "Center Window"
        case .place(.leftHalf): return "Left Half"
        case .place(.rightHalf): return "Right Half"
        case .place(.topLeft): return "Top Left"
        case .place(.topRight): return "Top Right"
        case .place(.bottomLeft): return "Bottom Left"
        case .place(.bottomRight): return "Bottom Right"
        case .place(.maximize): return "Maximize"
        case .toggleGrid: return "Show Alignment Grid"
        }
    }
}

struct Modifiers: OptionSet, Hashable, Codable {
    let rawValue: Int
    static let control = Modifiers(rawValue: 1)
    static let option = Modifiers(rawValue: 2)
    static let shift = Modifiers(rawValue: 4)
    static let command = Modifiers(rawValue: 8)
}

/// keyCode is a Carbon virtual key code. keyName is what the Settings window shows;
/// keyEquivalent is the character NSMenuItem needs to display the same key.
struct Shortcut: Hashable, Codable {
    let keyCode: UInt32
    let modifiers: Modifiers
    let keyName: String
    let keyEquivalent: String

    /// Modifier symbols in Apple's order (⌃⌥⇧⌘), then the key.
    var display: String {
        let symbols: [(Modifiers, String)] = [(.control, "⌃"), (.option, "⌥"), (.shift, "⇧"), (.command, "⌘")]
        return symbols.filter { modifiers.contains($0.0) }.map { $0.1 }.joined() + keyName
    }
}

// Keys whose name or menu character can't be derived from the typed character.
// Menu characters are NSEvent function-key scalars, written out so this file needs no AppKit.
private let specialKeys: [UInt32: (name: String, equivalent: String)] = [
    123: ("←", "\u{F702}"), 124: ("→", "\u{F703}"), 125: ("↓", "\u{F701}"), 126: ("↑", "\u{F700}"),
    36: ("↩", "\r"), 48: ("⇥", "\t"), 49: ("Space", " "), 117: ("⌦", "\u{F728}"), 51: ("⌫", "\u{8}"),
    76: ("⌤", "\u{3}"),
    115: ("Home", "\u{F729}"), 119: ("End", "\u{F72B}"), 116: ("PgUp", "\u{F72C}"), 121: ("PgDn", "\u{F72D}"),
    122: ("F1", "\u{F704}"), 120: ("F2", "\u{F705}"), 99: ("F3", "\u{F706}"), 118: ("F4", "\u{F707}"),
    96: ("F5", "\u{F708}"), 97: ("F6", "\u{F709}"), 98: ("F7", "\u{F70A}"), 100: ("F8", "\u{F70B}"),
    101: ("F9", "\u{F70C}"), 109: ("F10", "\u{F70D}"), 103: ("F11", "\u{F70E}"), 111: ("F12", "\u{F70F}"),
    105: ("F13", "\u{F710}"), 107: ("F14", "\u{F711}"), 113: ("F15", "\u{F712}"), 106: ("F16", "\u{F713}"),
    64: ("F17", "\u{F714}"), 79: ("F18", "\u{F715}"), 80: ("F19", "\u{F716}"),
]

// Keypad digits type the same characters as the number row, so name them apart.
private let keypadDigits: [UInt32: String] = [
    82: "0", 83: "1", 84: "2", 85: "3", 86: "4", 87: "5", 88: "6", 89: "7", 91: "8", 92: "9",
]

func makeShortcut(keyCode: UInt32, characters: String, modifiers: Modifiers) -> Shortcut {
    if let special = specialKeys[keyCode] {
        return Shortcut(keyCode: keyCode, modifiers: modifiers, keyName: special.name, keyEquivalent: special.equivalent)
    }
    if let digit = keypadDigits[keyCode] {
        return Shortcut(keyCode: keyCode, modifiers: modifiers, keyName: "Keypad \(digit)", keyEquivalent: digit)
    }
    // Dead keys type nothing and some keys type invisible control or private-use characters: show the key number instead.
    if characters.isEmpty || characters.unicodeScalars.contains(where: { [.control, .privateUse].contains($0.properties.generalCategory) }) {
        return Shortcut(keyCode: keyCode, modifiers: modifiers, keyName: "Key \(keyCode)", keyEquivalent: "")
    }
    return Shortcut(keyCode: keyCode, modifiers: modifiers,
                    keyName: characters.uppercased(), keyEquivalent: characters.lowercased())
}

let defaultShortcuts: [Action: Shortcut] = {
    let mods: Modifiers = [.control, .option]
    let keys: [(Action, UInt32, String)] = [
        (.place(.center), 8, "c"), (.place(.leftHalf), 123, ""), (.place(.rightHalf), 124, ""),
        (.place(.topLeft), 32, "u"), (.place(.topRight), 34, "i"), (.place(.bottomLeft), 38, "j"),
        (.place(.bottomRight), 40, "k"), (.place(.maximize), 36, "\r"), (.toggleGrid, 5, "g"),
    ]
    return Dictionary(uniqueKeysWithValues: keys.map { ($0.0, makeShortcut(keyCode: $0.1, characters: $0.2, modifiers: mods)) })
}()

enum ShortcutCheck: Equatable {
    case ok
    case needsModifier
    case reserved
    case duplicate(Action)
}

func check(_ s: Shortcut, for action: Action, in table: [Action: Shortcut]) -> ShortcutCheck {
    guard !s.modifiers.isDisjoint(with: [.control, .option, .command]) else { return .needsModifier }
    // ⌘ or ⇧⌘ alone belongs to app menus (⌘Q, ⌘W, ⇧⌘S…); a global hotkey there would steal it from every app.
    guard !s.modifiers.isDisjoint(with: [.control, .option]) else { return .reserved }
    for (other, existing) in table where other != action
        && existing.keyCode == s.keyCode && existing.modifiers == s.modifiers {
        return .duplicate(other)
    }
    return .ok
}

/// Carbon modifier mask for RegisterEventHotKey (controlKey, optionKey, shiftKey, cmdKey).
func carbonModifiers(_ m: Modifiers) -> UInt32 {
    var mask: UInt32 = 0
    if m.contains(.control) { mask |= 4096 }
    if m.contains(.option) { mask |= 2048 }
    if m.contains(.shift) { mask |= 512 }
    if m.contains(.command) { mask |= 256 }
    return mask
}

/// Saves the table as JSON keyed by action id. An action missing from the table has no shortcut.
func encodeShortcuts(_ t: [Action: Shortcut]) -> Data {
    let byID = Dictionary(uniqueKeysWithValues: t.map { ($0.key.id, $0.value) })
    return (try? JSONEncoder().encode(byID)) ?? Data()
}

/// Missing or unreadable data means the user never customized anything: use the defaults.
func decodeShortcuts(_ d: Data?) -> [Action: Shortcut] {
    guard let d, let byID = try? JSONDecoder().decode([String: Lenient].self, from: d) else { return defaultShortcuts }
    var table: [Action: Shortcut] = [:]
    for (id, entry) in byID {
        // An unreadable entry falls back to that action's default; the rest are kept.
        if let action = Action(id: id) { table[action] = entry.shortcut ?? defaultShortcuts[action] }
    }
    return table
}

private struct Lenient: Decodable {
    let shortcut: Shortcut?
    init(from decoder: Decoder) throws { shortcut = try? Shortcut(from: decoder) }
}
