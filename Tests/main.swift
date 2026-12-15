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

check(targetFrame(.maximize, window: w, visible: V) == V, "maximize")

if failures == 0 { print("all \(total) checks passed") }
exit(failures == 0 ? 0 : 1)
