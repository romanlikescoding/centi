import AppKit

/// The shortcut Settings window. Built when opened, released when closed.
/// All state lives in MenuController; this window reads and edits it through closures.
@MainActor
final class SettingsWindowController: NSObject, NSWindowDelegate {
    private let shortcuts: () -> [Action: Shortcut]
    private let registered: () -> Set<Action>
    private let isEnabled: () -> Bool
    private let onSet: (Action, Shortcut?) -> Void
    private let onRestore: () -> Void
    private let onRecording: (Bool) -> Void
    var onClose: (() -> Void)?

    private var window: NSWindow!
    private var boxes: [Action: NSButton] = [:]
    private var notes: [Action: NSTextField] = [:]
    private var messages: [Action: String] = [:]  // "Already used by …" etc., cleared on the next recording
    private var recording: Action?
    private var monitor: Any?

    init(shortcuts: @escaping () -> [Action: Shortcut], registered: @escaping () -> Set<Action>,
         isEnabled: @escaping () -> Bool, onSet: @escaping (Action, Shortcut?) -> Void,
         onRestore: @escaping () -> Void, onRecording: @escaping (Bool) -> Void) {
        self.shortcuts = shortcuts
        self.registered = registered
        self.isEnabled = isEnabled
        self.onSet = onSet
        self.onRestore = onRestore
        self.onRecording = onRecording
        super.init()
        buildWindow()
        refresh()
    }

    func show() {
        NSApp.activate(ignoringOtherApps: true)
        window.center()
        window.makeKeyAndOrderFront(nil)
    }

    // MARK: Layout

    private func buildWindow() {
        let rows = NSStackView()
        rows.orientation = .vertical
        rows.alignment = .leading
        rows.spacing = 8
        for (index, action) in Action.menuOrder.enumerated() {
            let label = NSTextField(labelWithString: action.title)
            label.widthAnchor.constraint(equalToConstant: 160).isActive = true

            let box = NSButton(title: "", target: self, action: #selector(boxClicked(_:)))
            box.bezelStyle = .rounded
            box.tag = index
            box.widthAnchor.constraint(equalToConstant: 140).isActive = true
            boxes[action] = box

            let note = NSTextField(labelWithString: "")
            note.textColor = .systemRed
            note.font = .systemFont(ofSize: NSFont.smallSystemFontSize)
            notes[action] = note

            let column = NSStackView(views: [box, note])
            column.orientation = .vertical
            column.alignment = .leading
            column.spacing = 2
            let row = NSStackView(views: [label, column])
            row.alignment = .firstBaseline
            rows.addArrangedSubview(row)
        }

        let help = NSTextField(wrappingLabelWithString: "Click a box and press new keys.\nEsc cancels · ⌫ removes the shortcut.")
        help.textColor = .secondaryLabelColor
        help.font = .systemFont(ofSize: NSFont.smallSystemFontSize)
        help.alignment = .center
        help.preferredMaxLayoutWidth = rows.fittingSize.width  // wrap to the rows' width instead of widening the window
        let restore = NSButton(title: "Restore Defaults", target: self, action: #selector(restoreClicked))
        restore.bezelStyle = .rounded

        let content = NSStackView(views: [rows, help, restore])
        content.orientation = .vertical
        content.alignment = .centerX
        content.spacing = 14
        content.edgeInsets = NSEdgeInsets(top: 20, left: 20, bottom: 20, right: 20)
        content.setCustomSpacing(8, after: help)
        // Centered stacks don't apply side insets on their own; pin the rows to give the window its side margins.
        rows.leadingAnchor.constraint(equalTo: content.leadingAnchor, constant: 20).isActive = true
        rows.trailingAnchor.constraint(equalTo: content.trailingAnchor, constant: -20).isActive = true

        window = SettingsPanel(contentRect: .zero, styleMask: [.titled, .closable], backing: .buffered, defer: false)
        window.title = "centi Settings"
        window.isReleasedWhenClosed = false
        window.delegate = self
        window.contentView = content
    }

    /// Fits the window to its content, keeping the title bar where it is when a red note appears or goes away.
    private func fitWindow() {
        guard let content = window.contentView else { return }
        let size = window.frameRect(forContentRect: NSRect(origin: .zero, size: content.fittingSize)).size
        let top = window.frame.maxY
        window.setFrame(NSRect(x: window.frame.minX, y: top - size.height, width: size.width, height: size.height), display: true)
    }

    func refresh() {
        let table = shortcuts()
        let live = registered()
        for action in Action.menuOrder {
            boxes[action]?.title = recording == action ? "Type shortcut…" : (table[action]?.display ?? "None")
            var note = messages[action]
            if note == nil, isEnabled(), table[action] != nil, !live.contains(action) {
                note = "In use by another app"
            }
            notes[action]?.stringValue = note ?? ""
            notes[action]?.isHidden = note == nil
        }
        fitWindow()
    }

    // MARK: Recording

    @objc private func boxClicked(_ sender: NSButton) {
        let action = Action.menuOrder[sender.tag]
        let wasRecordingThis = recording == action
        stopRecording()
        if !wasRecordingThis { startRecording(action) }
    }

    private func startRecording(_ action: Action) {
        messages.removeAll()
        recording = action
        onRecording(true)
        // Local monitor: only sees events sent to centi, and only while a box is recording.
        monitor = NSEvent.addLocalMonitorForEvents(matching: [.keyDown, .leftMouseDown]) { [weak self] event in
            // Local monitors run on the main thread; only a Bool crosses into main-actor code.
            nonisolated(unsafe) let e = event
            let swallow = MainActor.assumeIsolated { self?.handle(e) ?? false }
            return swallow ? nil : event
        }
        refresh()
    }

    private func stopRecording() {
        guard recording != nil else { return }
        if let monitor { NSEvent.removeMonitor(monitor) }
        monitor = nil
        recording = nil
        onRecording(false)
        refresh()
    }

    /// Returns true when the event was used for recording and must not reach anything else.
    private func handle(_ event: NSEvent) -> Bool {
        guard let action = recording else { return false }
        if event.type == .leftMouseDown {
            // A click on a box is handled by boxClicked; a click anywhere else cancels.
            if let box = boxes[action], event.window == window,
               box.bounds.contains(box.convert(event.locationInWindow, from: nil)) { return false }
            stopRecording()
            return false
        }

        let flags = event.modifierFlags.intersection(.deviceIndependentFlagsMask)
        var mods: Modifiers = []
        if flags.contains(.control) { mods.insert(.control) }
        if flags.contains(.option) { mods.insert(.option) }
        if flags.contains(.shift) { mods.insert(.shift) }
        if flags.contains(.command) { mods.insert(.command) }

        switch event.keyCode {
        case 53:  // Esc
            stopRecording()
            return true
        case 51 where mods.isEmpty, 117 where mods.isEmpty:  // ⌫ / ⌦ on their own
            onSet(action, nil)
            stopRecording()
            return true
        default:
            break
        }

        let shortcut = makeShortcut(keyCode: UInt32(event.keyCode),
                                    characters: event.charactersIgnoringModifiers ?? "", modifiers: mods)
        switch check(shortcut, for: action, in: shortcuts()) {
        case .ok: onSet(action, shortcut)
        case .needsModifier: messages[action] = "Use ⌃ or ⌥"
        case .reserved: messages[action] = "⌘ shortcuts need ⌃ or ⌥ too"
        case .duplicate(let other): messages[action] = "Already used by \(other.title)"
        }
        stopRecording()
        return true
    }

    @objc private func restoreClicked() {
        stopRecording()
        messages.removeAll()
        onRestore()
        refresh()
    }

    // MARK: NSWindowDelegate

    func windowDidResignKey(_ notification: Notification) {
        // Leaving the window mid-recording would otherwise keep every hotkey paused.
        stopRecording()
    }

    func windowWillClose(_ notification: Notification) {
        stopRecording()
        // Hand focus back to the app the user was in, so the next shortcut acts on its window.
        NSApp.hide(nil)
        onClose?()
    }
}

/// centi has no main menu, so the window handles ⌘W and Esc itself.
/// While a box is recording, the key monitor sees these keys first and records or cancels instead.
private final class SettingsPanel: NSWindow {
    override func cancelOperation(_ sender: Any?) { performClose(nil) }

    override func performKeyEquivalent(with event: NSEvent) -> Bool {
        if event.modifierFlags.intersection(.deviceIndependentFlagsMask) == .command,
           event.charactersIgnoringModifiers == "w" {
            performClose(nil)
            return true
        }
        return super.performKeyEquivalent(with: event)
    }
}
