import AppKit
import ApplicationServices
import ServiceManagement

@MainActor
final class MenuController: NSObject, NSMenuDelegate {
    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)

    private var hotKeys: HotKeys!
    private var registered = Set<Action>()
    private let grid = GridOverlay()

    private var shortcutsEnabled: Bool {
        get { UserDefaults.standard.bool(forKey: "shortcutsEnabled") }
        set { UserDefaults.standard.set(newValue, forKey: "shortcutsEnabled") }
    }

    private var gridVisible: Bool {
        get { UserDefaults.standard.bool(forKey: "gridVisible") }
        set { UserDefaults.standard.set(newValue, forKey: "gridVisible") }
    }

    override init() {
        super.init()
        UserDefaults.standard.register(defaults: ["shortcutsEnabled": true, "gridVisible": false])
        grid.isVisible = gridVisible
        hotKeys = HotKeys { [weak self] action in self?.perform(action) }
        if shortcutsEnabled { registered = hotKeys.register(shortcutTable) }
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
        let placements: [(String, Placement)?] = [
            ("Center Window", .center), nil,
            ("Left Half", .leftHalf), ("Right Half", .rightHalf),
            ("Top Left", .topLeft), ("Top Right", .topRight),
            ("Bottom Left", .bottomLeft), ("Bottom Right", .bottomRight),
            ("Maximize", .maximize),
        ]
        for entry in placements {
            guard let (title, placement) = entry else { menu.addItem(.separator()); continue }
            let item = NSMenuItem(title: title, action: #selector(placeWindow(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = placement
            if let sc = shortcutTable[.place(placement)], registered.contains(.place(placement)) {
                item.keyEquivalent = sc.keyEquivalent
                item.keyEquivalentModifierMask = [.control, .option]
            }
            menu.addItem(item)
        }
        menu.addItem(.separator())
        let gridItem = NSMenuItem(title: "Show Alignment Grid", action: #selector(toggleGrid), keyEquivalent: "")
        gridItem.target = self
        gridItem.state = grid.isVisible ? .on : .off
        if let sc = shortcutTable[.toggleGrid], registered.contains(.toggleGrid) {
            gridItem.keyEquivalent = sc.keyEquivalent
            gridItem.keyEquivalentModifierMask = [.control, .option]
        }
        menu.addItem(gridItem)
        menu.addItem(.separator())
        let shortcuts = NSMenuItem(title: "Shortcuts Enabled", action: #selector(toggleShortcuts), keyEquivalent: "")
        shortcuts.target = self
        shortcuts.state = shortcutsEnabled ? .on : .off
        menu.addItem(shortcuts)
        let login = NSMenuItem(title: "Launch at Login", action: #selector(toggleLaunchAtLogin), keyEquivalent: "")
        login.target = self
        switch SMAppService.mainApp.status {
        case .enabled: login.state = .on
        case .requiresApproval: login.state = .mixed
        default: login.state = .off
        }
        menu.addItem(login)
        if !AXIsProcessTrusted() {
            let item = NSMenuItem(title: "Grant Accessibility Access…", action: #selector(openAccessibilitySettings), keyEquivalent: "")
            item.target = self
            menu.addItem(item)
        }
        menu.addItem(.separator())
        menu.addItem(NSMenuItem(title: "Quit centi", action: #selector(NSApplication.terminate(_:)), keyEquivalent: ""))
    }

    private func perform(_ action: Action) {
        switch action {
        case .place(let p): WindowMover.apply(p)
        case .toggleGrid: toggleGrid()
        }
    }

    @objc private func toggleGrid() {
        grid.isVisible.toggle()
        gridVisible = grid.isVisible
    }

    @objc private func toggleShortcuts() {
        shortcutsEnabled.toggle()
        if shortcutsEnabled {
            registered = hotKeys.register(shortcutTable)
        } else {
            hotKeys.unregisterAll()
            registered = []
        }
    }

    @objc private func toggleLaunchAtLogin() {
        if SMAppService.mainApp.status == .requiresApproval {
            SMAppService.openSystemSettingsLoginItems()
            return
        }
        do {
            if SMAppService.mainApp.status == .enabled { try SMAppService.mainApp.unregister() }
            else { try SMAppService.mainApp.register() }
        } catch {
            NSSound.beep()
        }
    }

    @objc private func placeWindow(_ sender: NSMenuItem) {
        if let p = sender.representedObject as? Placement { WindowMover.apply(p) }
    }

    @objc private func openAccessibilitySettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
            NSWorkspace.shared.open(url)
        }
    }
}
