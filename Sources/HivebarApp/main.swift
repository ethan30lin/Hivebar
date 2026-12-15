import AppKit
import HivebarCore

final class AppDelegate: NSObject, NSApplicationDelegate {
    private let model = BarModel()
    private lazy var status = StatusItemController(model)
    private lazy var settings = SettingsWindow(model)
    private lazy var panel = ItemPanel()
    private var ready = false
    private var pending: [URL] = []

    func applicationDidFinishLaunching(_ notification: Notification) {
        model.engine.dividers.install()
        status.settings = { [weak self] in self?.settings.show() }
        status.install()
        model.presentPanel = { [weak self] mode in
            guard let self else { return }
            self.panel.show(self.model, mode: mode)
        }
        panel.didDismiss = { [weak self] in self?.model.iconChanged?() }
        model.dismissPanel = { [weak self] in self?.panel.orderOut(nil) }
        model.panelFrame = { [weak self] in
            guard let self, self.panel.isVisible else { return nil }
            return self.panel.frame
        }
        // Explain Accessibility before requesting it. The user can opt in from Settings.
        model.start()
        ready = true
        if !pending.isEmpty { application(NSApp, open: pending); pending = [] }
        else if !AXClient.isTrusted || CommandLine.arguments.contains("--settings") { settings.show() }
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        settings.show(); return true
    }

    func application(_ application: NSApplication, open urls: [URL]) {
        guard ready else { pending += urls; return }
        for url in urls where url.scheme == "hivebar" {
            switch url.host {
            case "settings": settings.show()
            case "toggle": model.toggle()
            case "hide-all": model.set(.collapsed)
            case "show": model.set(.expanded)
            case "show-all": model.set(.all)
            case "panel": model.showPanel(search: false)
            case "search": model.showPanel(search: true)
            default: break
            }
        }
    }

    func applicationWillTerminate(_ notification: Notification) {
        model.engine.dividers.set(.all)
        Log.info("Hivebar terminating — hidden zones restored")
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
