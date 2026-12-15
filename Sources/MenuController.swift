import AppKit
import ApplicationServices

@MainActor
final class MenuController: NSObject, NSMenuDelegate {
    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)

    override init() {
        super.init()
        if let button = statusItem.button {
            button.image = NSImage(systemSymbolName: "rectangle.center.inset.filled", accessibilityDescription: "centi")
        }
        let menu = NSMenu()
        menu.delegate = self
        statusItem.menu = menu
        if !AXIsProcessTrusted() {
            let key = "AXTrustedCheckOptionPrompt" // kAXTrustedCheckOptionPrompt, spelled out to avoid a concurrency warning
            _ = AXIsProcessTrustedWithOptions([key: true] as CFDictionary)
        }
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()
        if !AXIsProcessTrusted() {
            let item = NSMenuItem(title: "Grant Accessibility Access…", action: #selector(openAccessibilitySettings), keyEquivalent: "")
            item.target = self
            menu.addItem(item)
            menu.addItem(.separator())
        }
        menu.addItem(NSMenuItem(title: "Quit centi", action: #selector(NSApplication.terminate(_:)), keyEquivalent: ""))
    }

    @objc private func openAccessibilitySettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
            NSWorkspace.shared.open(url)
        }
    }
}
