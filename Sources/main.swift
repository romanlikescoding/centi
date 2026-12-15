import AppKit

MainActor.assumeIsolated {
    let app = NSApplication.shared
    app.setActivationPolicy(.accessory)
    let menu = MenuController()
    withExtendedLifetime(menu) { app.run() }
}
