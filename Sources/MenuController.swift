import AppKit
import ApplicationServices
import ServiceManagement

@MainActor
final class MenuController: NSObject, NSMenuDelegate {
    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)

    private var hotKeys: HotKeys!
    private(set) var shortcuts: [Action: Shortcut] = decodeShortcuts(UserDefaults.standard.data(forKey: "shortcuts"))
    private(set) var registered = Set<Action>()
    private var hotKeysPaused = false
    private var settings: SettingsWindowController?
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
        // When centi's last titled window (Settings, About) closes, hand focus back to the app the user was in,
        // or the next shortcut targets centi and moves nothing. macOS makes a new About panel each time, so watch all windows.
        NotificationCenter.default.addObserver(forName: NSWindow.willCloseNotification, object: nil, queue: .main) { note in
            MainActor.assumeIsolated {
                guard let closing = note.object as? NSWindow, closing.styleMask.contains(.titled) else { return }
                if !NSApp.windows.contains(where: { $0 !== closing && $0.isVisible && $0.styleMask.contains(.titled) }) { NSApp.hide(nil) }
            }
        }
        UserDefaults.standard.register(defaults: ["shortcutsEnabled": true, "gridVisible": false])
        grid.isVisible = gridVisible
        hotKeys = HotKeys { [weak self] action in self?.perform(action) }
        reregister()
        if let button = statusItem.button {
            button.image = makeStatusIcon()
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
            showShortcut(of: .place(placement), on: item)
            menu.addItem(item)
        }
        menu.addItem(.separator())
        let gridItem = NSMenuItem(title: "Show Alignment Grid", action: #selector(toggleGrid), keyEquivalent: "")
        gridItem.target = self
        gridItem.state = grid.isVisible ? .on : .off
        showShortcut(of: .toggleGrid, on: gridItem)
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
        let settingsItem = NSMenuItem(title: "Settings…", action: #selector(openSettings), keyEquivalent: ",")
        settingsItem.target = self
        settingsItem.keyEquivalentModifierMask = [.command]
        menu.addItem(settingsItem)
        let about = NSMenuItem(title: "About centi", action: #selector(showAbout), keyEquivalent: "")
        about.target = self
        menu.addItem(about)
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
        reregister()
        settings?.refresh()
    }

    var isShortcutsEnabled: Bool { shortcutsEnabled }

    /// nil removes the action's shortcut.
    func setShortcut(_ s: Shortcut?, for action: Action) {
        shortcuts[action] = s
        saveAndReregister()
    }

    func restoreDefaults() {
        shortcuts = defaultShortcuts
        saveAndReregister()
    }

    /// Pausing lets the Settings window record a combo centi itself uses. `registered` is kept as is.
    func pauseHotKeys(_ paused: Bool) {
        hotKeysPaused = paused
        if paused { hotKeys.unregisterAll() } else { reregister() }
    }

    private func saveAndReregister() {
        UserDefaults.standard.set(encodeShortcuts(shortcuts), forKey: "shortcuts")
        reregister()
    }

    private func reregister() {
        guard !hotKeysPaused else { return }  // registers on unpause
        if shortcutsEnabled {
            registered = hotKeys.register(shortcuts)
        } else {
            hotKeys.unregisterAll()
            registered = []
        }
    }

    private func showShortcut(of action: Action, on item: NSMenuItem) {
        guard let sc = shortcuts[action], registered.contains(action) else { return }
        item.keyEquivalent = sc.keyEquivalent
        var mask: NSEvent.ModifierFlags = []
        if sc.modifiers.contains(.control) { mask.insert(.control) }
        if sc.modifiers.contains(.option) { mask.insert(.option) }
        if sc.modifiers.contains(.shift) { mask.insert(.shift) }
        if sc.modifiers.contains(.command) { mask.insert(.command) }
        item.keyEquivalentModifierMask = mask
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

    @objc private func showAbout() {
        NSApp.activate(ignoringOtherApps: true)
        NSApp.orderFrontStandardAboutPanel(options: [
            .credits: NSAttributedString(string: "Perfect window alignment from the menu bar.\ngithub.com/romanlikescoding/centi",
                                         attributes: [.font: NSFont.systemFont(ofSize: NSFont.smallSystemFontSize),
                                                      .foregroundColor: NSColor.secondaryLabelColor]),
        ])
    }

    @objc private func openSettings() {
        if settings == nil {
            let controller = SettingsWindowController(
                shortcuts: { [weak self] in self?.shortcuts ?? [:] },
                registered: { [weak self] in self?.registered ?? [] },
                isEnabled: { [weak self] in self?.isShortcutsEnabled ?? false },
                onSet: { [weak self] action, shortcut in self?.setShortcut(shortcut, for: action) },
                onRestore: { [weak self] in self?.restoreDefaults() },
                onRecording: { [weak self] recording in self?.pauseHotKeys(recording) })
            controller.onClose = { [weak self] in self?.settings = nil }
            settings = controller
        }
        settings?.show()
    }

    @objc private func openAccessibilitySettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
            NSWorkspace.shared.open(url)
        }
    }
}
