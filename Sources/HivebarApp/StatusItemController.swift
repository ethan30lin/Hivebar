import AppKit
import HivebarCore

final class StatusItemController: NSObject {
    private let model: BarModel
    var settings: (() -> Void)?
    private var button: NSStatusBarButton? { model.engine.dividers.controlItem.button }

    init(_ model: BarModel) { self.model = model }

    func install() {
        guard let button else { return }
        button.target = self
        button.action = #selector(clicked)
        button.sendAction(on: [.leftMouseUp, .rightMouseUp])
        button.addTrackingArea(NSTrackingArea(rect: .zero, options: [.mouseEnteredAndExited, .activeAlways, .inVisibleRect], owner: self))
        model.iconChanged = { [weak self] in self?.refresh() }
        refresh()
    }

    @objc func mouseEntered(with event: NSEvent) { model.hover(true) }
    @objc func mouseExited(with event: NSEvent) { model.hover(false) }

    static func dots(hollow: Bool) -> NSImage {
        // Same footprint in both states so neighbours never shift when toggling.
        let image = NSImage(size: NSSize(width: 18, height: 16), flipped: false) { _ in
            NSColor.black.set()
            for x: CGFloat in [2, 9, 16] {
                let radius: CGFloat = hollow ? 1.5 : 2
                let dot = NSBezierPath(ovalIn: NSRect(x: x - radius, y: 8 - radius, width: 2 * radius, height: 2 * radius))
                if hollow { dot.lineWidth = 1; dot.stroke() } else { dot.fill() }
            }
            return true
        }
        image.isTemplate = true
        return image
    }

    private func refresh() {
        let config = model.config
        let expanded = model.state != .collapsed || model.panelVisible
        let text = config.iconText.trimmingCharacters(in: .whitespacesAndNewlines)
        let symbol = config.iconKind == .sfSymbol ? NSImage(systemSymbolName: text, accessibilityDescription: "Hivebar") : nil
        let useText = (config.iconKind == .emoji || config.iconKind == .text) && !text.isEmpty
        button?.image = useText ? nil : (symbol ?? Self.dots(hollow: expanded))
        button?.title = useText ? String(text.prefix(5)) : ""
        let label = model.panelVisible ? L10n.text("Expanded", "已展开") : model.state.label
        button?.toolTip = L10n.text("Hivebar · \(label)\nClick to toggle, right-click for settings", "Hivebar · \(label)\n单击切换，右键打开设置菜单")
        button?.setAccessibilityLabel("Hivebar")
    }

    @objc private func clicked() {
        model.hover(false)
        let event = NSApp.currentEvent
        guard event?.type == .rightMouseUp || event?.modifierFlags.contains(.control) == true else {
            model.toggle(); return
        }
        guard let button else { return }
        let menu = NSMenu()
        func add(_ title: String, _ action: Selector, _ key: String = "") {
            let item = menu.addItem(withTitle: title, action: action, keyEquivalent: key)
            item.target = self
        }
        menu.addItem(withTitle: "Hivebar · \(model.state.label)", action: nil, keyEquivalent: "")
        menu.addItem(.separator())
        add(model.state == .collapsed ? L10n.text("Reveal Hidden", "展开隐藏区") : L10n.text("Collapse Hidden", "收起隐藏区"), #selector(toggle))
        add(L10n.text("Show All Sections", "全部显示（包括始终隐藏）"), #selector(showAll))
        add(L10n.text("Open Strip", "打开副栏"), #selector(panel))
        add(L10n.text("Search Menu Bar…", "搜索菜单栏…"), #selector(search), "f")
        menu.addItem(.separator())
        add(L10n.text("Settings…", "设置…"), #selector(openSettings), ",")
        menu.addItem(withTitle: L10n.text("Quit Hivebar", "退出 Hivebar"), action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        menu.popUp(positioning: nil, at: NSPoint(x: 0, y: button.isFlipped ? button.bounds.height : 0), in: button)
    }

    @objc private func toggle() { model.set(model.state.toggled) }
    @objc private func showAll() { model.set(.all) }
    @objc private func panel() { model.showPanel(search: false) }
    @objc private func search() { model.showPanel(search: true) }
    @objc private func openSettings() { settings?() }
}
