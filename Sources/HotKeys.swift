import Carbon

@MainActor
final class HotKeys {
    private static var actions: [UInt32: Action] = [:]
    private static var onAction: ((Action) -> Void)?
    private static var handlerInstalled = false

    private var refs: [EventHotKeyRef] = []

    init(onAction: @escaping (Action) -> Void) {
        HotKeys.onAction = onAction
    }

    /// Registers each shortcut with its own modifiers. Returns the actions that registered successfully.
    func register(_ table: [Action: Shortcut]) -> Set<Action> {
        unregisterAll()
        installHandlerIfNeeded()
        var ok = Set<Action>()
        var nextID: UInt32 = 1
        for (action, shortcut) in table {
            var ref: EventHotKeyRef?
            // Exclusive: fails when another app holds the combo exclusively, so Settings can flag the clash.
            // Apps that register non-exclusively still share the combo undetected.
            let id = EventHotKeyID(signature: 0x63656E74 /* 'cent' */, id: nextID)
            let status = RegisterEventHotKey(shortcut.keyCode, carbonModifiers(shortcut.modifiers), id,
                                             GetApplicationEventTarget(), UInt32(kEventHotKeyExclusive), &ref)
            if status == noErr, let ref {
                refs.append(ref)
                HotKeys.actions[nextID] = action
                ok.insert(action)
            }
            nextID += 1
        }
        return ok
    }

    func unregisterAll() {
        for ref in refs { UnregisterEventHotKey(ref) }
        refs.removeAll()
        HotKeys.actions.removeAll()
    }

    private func installHandlerIfNeeded() {
        guard !HotKeys.handlerInstalled else { return }
        var spec = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        // Non-capturing C callback; application event target callbacks run on the main thread.
        let status = InstallEventHandler(GetApplicationEventTarget(), { _, event, _ in
            var id = EventHotKeyID()
            guard let event,
                  GetEventParameter(event, EventParamName(kEventParamDirectObject), EventParamType(typeEventHotKeyID),
                                    nil, MemoryLayout<EventHotKeyID>.size, nil, &id) == noErr
            else { return OSStatus(eventNotHandledErr) }
            guard id.signature == 0x63656E74 else { return OSStatus(eventNotHandledErr) }
            let handled = MainActor.assumeIsolated { () -> Bool in
                guard let action = HotKeys.actions[id.id] else { return false }
                HotKeys.onAction?(action)
                return true
            }
            return handled ? noErr : OSStatus(eventNotHandledErr)
        }, 1, &spec, nil, nil)
        HotKeys.handlerInstalled = status == noErr
    }
}
