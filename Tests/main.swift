import CoreGraphics
import Foundation

var failures = 0
var total = 0
func check(_ ok: Bool, _ name: String) {
    total += 1
    if !ok { failures += 1; print("FAIL: \(name)") }
}

let V = CGRect(x: 0, y: 25, width: 2560, height: 1415)
let V3 = CGRect(x: 0, y: 0, width: 101, height: 51)

check(targetFrame(.center, window: CGRect(x: 100, y: 300, width: 2247, height: 1127), visible: V)
      == CGRect(x: 156, y: 169, width: 2247, height: 1127), "center keeps size")

let V2 = CGRect(x: 80, y: 25, width: 2480, height: 1415)
check(targetFrame(.center, window: CGRect(x: 0, y: 0, width: 1000, height: 800), visible: V2)
      == CGRect(x: 820, y: 332, width: 1000, height: 800), "center with dock on left")

check(targetFrame(.center, window: CGRect(x: 0, y: 0, width: 10, height: 10), visible: V3).origin
      == CGPoint(x: 45, y: 20), "center odd remainder goes right/bottom")

check(targetFrame(.center, window: CGRect(x: 0, y: 0, width: 3000, height: 2000), visible: V) == V,
      "center shrinks oversized")

let w = CGRect(x: 10, y: 10, width: 500, height: 500)
check(targetFrame(.leftHalf, window: w, visible: V) == CGRect(x: 0, y: 25, width: 1280, height: 1415), "left half")
check(targetFrame(.rightHalf, window: w, visible: V) == CGRect(x: 1280, y: 25, width: 1280, height: 1415), "right half")

check(targetFrame(.leftHalf, window: w, visible: V3) == CGRect(x: 0, y: 0, width: 50, height: 51)
      && targetFrame(.rightHalf, window: w, visible: V3) == CGRect(x: 50, y: 0, width: 51, height: 51),
      "halves tile on odd width")

check(targetFrame(.topLeft, window: w, visible: V3) == CGRect(x: 0, y: 0, width: 50, height: 25), "corner topLeft odd")
check(targetFrame(.topRight, window: w, visible: V3) == CGRect(x: 50, y: 0, width: 51, height: 25), "corner topRight odd")
check(targetFrame(.bottomLeft, window: w, visible: V3) == CGRect(x: 0, y: 25, width: 50, height: 26), "corner bottomLeft odd")
check(targetFrame(.bottomRight, window: w, visible: V3) == CGRect(x: 50, y: 25, width: 51, height: 26), "corner bottomRight odd")

check(targetFrame(.center, window: CGRect(x: 0, y: 0, width: 3000, height: 800), visible: V)
      == CGRect(x: 0, y: 332, width: 2560, height: 800), "center shrinks one axis")
check(targetFrame(.topLeft, window: w, visible: V) == CGRect(x: 0, y: 25, width: 1280, height: 707)
      && targetFrame(.bottomRight, window: w, visible: V) == CGRect(x: 1280, y: 732, width: 1280, height: 708),
      "corners on V")

check(targetFrame(.maximize, window: w, visible: V) == V, "maximize")

check(axRect(cocoa: CGRect(x: 0, y: 0, width: 2560, height: 1415), primaryHeight: 1440)
      == CGRect(x: 0, y: 25, width: 2560, height: 1415), "flip primary")
check(axRect(cocoa: CGRect(x: 0, y: 1440, width: 2560, height: 1600), primaryHeight: 1440)
      == CGRect(x: 0, y: -1600, width: 2560, height: 1600), "flip screen above primary")
check(axRect(cocoa: CGRect(x: -2560, y: 0, width: 2560, height: 1600), primaryHeight: 1440)
      == CGRect(x: -2560, y: -160, width: 2560, height: 1600), "flip screen left of primary")

let screens = [CGRect(x: 0, y: 0, width: 2560, height: 1440), CGRect(x: -2560, y: -160, width: 2560, height: 1600)]
check(screenIndex(for: CGRect(x: -300, y: 100, width: 1000, height: 600), screens: screens) == 0, "screen by largest overlap")
check(screenIndex(for: CGRect(x: -2000, y: 100, width: 800, height: 600), screens: screens) == 1, "window on left screen")
check(screenIndex(for: CGRect(x: 9000, y: 9000, width: 10, height: 10), screens: screens) == nil, "window on no screen")

let primaryH: CGFloat = 1440
let builtInAX = axRect(cocoa: CGRect(x: 555, y: -900, width: 1440, height: 900), primaryHeight: primaryH)
check(builtInAX == CGRect(x: 555, y: 1440, width: 1440, height: 900), "built-in below external flips to AX")
check(screenIndex(for: CGRect(x: 700, y: 1500, width: 800, height: 600),
                  screens: [CGRect(x: 0, y: 0, width: 2560, height: 1440), builtInAX]) == 1, "window on built-in below external")

check(anchoredFrame(.rightHalf, size: CGSize(width: 1600, height: 1415), visible: V)
      == CGRect(x: 960, y: 25, width: 1600, height: 1415), "refit right half with min width")
check(anchoredFrame(.center, size: CGSize(width: 900, height: 700), visible: V)
      == CGRect(x: 830, y: 382, width: 900, height: 700), "refit center with refused size")

let g = gridLines(size: CGSize(width: 2560, height: 1415))
check(g.center == CGPoint(x: 1280, y: 707.5) && g.quarterXs == [640, 1920] && g.quarterYs == [353.75, 1061.25],
      "grid lines")

// Rule: n = width*scale device px; even n -> center on a pixel boundary (round), odd n -> on a pixel center (floor + 0.5).
check(snapLineCenter(1280, lineWidth: 1, scale: 1) == 1280.5, "snap 1x 1pt")
check(snapLineCenter(1280, lineWidth: 3, scale: 1) == 1280.5, "snap 1x 3pt halo")
check(snapLineCenter(353.75, lineWidth: 1, scale: 2) == 354.0, "snap 2x 1pt boundary")
check(snapLineCenter(707.5, lineWidth: 1, scale: 1) == 707.5, "snap 1x already centered")

check(targetPID(frontmost: nil, own: 42) == nil, "targetPID nil frontmost")
check(targetPID(frontmost: 42, own: 42) == nil, "targetPID self")
check(targetPID(frontmost: 7, own: 42) == 7, "targetPID other")

let allActions: [Action] = Placement.allCases.map { .place($0) } + [.toggleGrid]
check(allActions.count == 9 && allActions.allSatisfy { defaultShortcuts[$0] != nil } && defaultShortcuts.count == 9, "shortcut table complete")
check(Set(defaultShortcuts.values.map { $0.keyCode }).count == 9, "shortcut keycodes unique")
check(defaultShortcuts[.place(.center)]!.keyCode == 8, "center is C")

// Shortcut model (settings window)
check(defaultShortcuts[.place(.center)]!.display == "⌃⌥C" && defaultShortcuts[.place(.leftHalf)]!.display == "⌃⌥←", "default display")
check(makeShortcut(keyCode: 0, characters: "a", modifiers: [.command, .shift, .control]).display == "⌃⇧⌘A", "display order")
let ret = makeShortcut(keyCode: 36, characters: "\r", modifiers: [.control])
let f1 = makeShortcut(keyCode: 122, characters: "\u{F704}", modifiers: [.control])
let space = makeShortcut(keyCode: 49, characters: " ", modifiers: [.control])
check(ret.keyName == "↩" && ret.keyEquivalent == "\r" && f1.keyName == "F1" && f1.keyEquivalent == "\u{F704}"
      && space.keyName == "Space" && space.keyEquivalent == " ", "special keys")
check(carbonModifiers([.control, .option]) == 6144 && carbonModifiers([.command, .shift]) == 768, "carbon mask")
check(check(makeShortcut(keyCode: 0, characters: "a", modifiers: []), for: .place(.center), in: defaultShortcuts) == .needsModifier, "needs modifier")
check(check(makeShortcut(keyCode: 0, characters: "a", modifiers: [.shift]), for: .place(.center), in: defaultShortcuts) == .needsModifier, "shift only rejected")
let ctrlOptC = makeShortcut(keyCode: 8, characters: "c", modifiers: [.control, .option])
check(check(ctrlOptC, for: .place(.leftHalf), in: defaultShortcuts) == .duplicate(.place(.center)), "duplicate detected")
check(check(ctrlOptC, for: .place(.center), in: defaultShortcuts) == .ok, "same action not duplicate")
check(decodeShortcuts(encodeShortcuts(defaultShortcuts)) == defaultShortcuts, "round trip")
var withoutGrid = defaultShortcuts
withoutGrid[.toggleGrid] = nil
let reloaded = decodeShortcuts(encodeShortcuts(withoutGrid))
check(reloaded[.toggleGrid] == nil && reloaded.count == 8, "cleared survives round trip")
check(decodeShortcuts(Data("nope".utf8)) == defaultShortcuts && decodeShortcuts(nil) == defaultShortcuts, "garbage decodes to defaults")
check(Action.menuOrder.count == 9 && Action.menuOrder.allSatisfy { Action(id: $0.id) == $0 }, "ids round trip")

// Release polish
check(Action.menuOrder.map { $0.id } == ["center", "leftHalf", "rightHalf", "topLeft", "topRight",
                                         "bottomLeft", "bottomRight", "maximize", "toggleGrid"], "saved ids pinned")
let del = makeShortcut(keyCode: 51, characters: "\u{7F}", modifiers: [.control, .option])
let padEnter = makeShortcut(keyCode: 76, characters: "\u{3}", modifiers: [.control, .option])
let pad5 = makeShortcut(keyCode: 87, characters: "5", modifiers: [.control, .option])
check(del.display == "⌃⌥⌫" && del.keyEquivalent == "\u{8}" && padEnter.display == "⌃⌥⌤" && pad5.display == "⌃⌥Keypad 5",
      "delete and keypad keys named")
let dead = makeShortcut(keyCode: 10, characters: "", modifiers: [.control])
let ctrlChar = makeShortcut(keyCode: 110, characters: "\u{10}", modifiers: [.control])
check(dead.keyName == "Key 10" && dead.keyEquivalent == "" && ctrlChar.keyName == "Key 110", "unprintable keys fall back to key number")
check(check(makeShortcut(keyCode: 12, characters: "q", modifiers: [.command]), for: .place(.center), in: defaultShortcuts) == .reserved
      && check(makeShortcut(keyCode: 0, characters: "a", modifiers: [.command, .shift]), for: .place(.center), in: defaultShortcuts) == .reserved,
      "command alone reserved")
check(check(makeShortcut(keyCode: 8, characters: "c", modifiers: [.command, .control]), for: .place(.center), in: defaultShortcuts) == .ok
      && check(makeShortcut(keyCode: 8, characters: "c", modifiers: [.command, .option]), for: .place(.center), in: defaultShortcuts) == .ok,
      "command with control or option allowed")
check(makeShortcut(keyCode: 105, characters: "\u{F710}", modifiers: [.control]).keyName == "F13"
      && makeShortcut(keyCode: 80, characters: "\u{F716}", modifiers: [.control]).keyName == "F19"
      && makeShortcut(keyCode: 114, characters: "\u{F746}", modifiers: [.control]).keyName == "Key 114", "F13-F19 named, other private-use keys fall back")
var custom = defaultShortcuts
custom[.place(.center)] = makeShortcut(keyCode: 8, characters: "c", modifiers: [.control, .option, .command])
var json = try! JSONSerialization.jsonObject(with: encodeShortcuts(custom)) as! [String: Any]
json["leftHalf"] = ["junk": 1]
let partly = decodeShortcuts(try! JSONSerialization.data(withJSONObject: json))
check(partly.count == 9 && partly[.place(.center)] == custom[.place(.center)] && partly[.place(.leftHalf)] == defaultShortcuts[.place(.leftHalf)],
      "one bad entry keeps the rest")

if failures == 0 { print("all \(total) checks passed") }
else { print("\(failures) of \(total) checks failed") }
exit(failures == 0 ? 0 : 1)
