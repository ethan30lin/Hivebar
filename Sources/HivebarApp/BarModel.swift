import AppKit
import ServiceManagement
import HivebarCore

final class BarModel: ObservableObject {
    let engine = LayoutEngine()
    let hotkey = Hotkey()
    @Published private(set) var config = ConfigStore.shared.config
    @Published private(set) var state: Visibility = .collapsed
    @Published private(set) var items: [MenuBarItemModel] = []
    @Published private(set) var inputSource = InputSourcePresentation.current()
    private var inputObserver: NSObjectProtocol?

    func displayName(_ item: MenuBarItemModel) -> String {
        item.isInputMenu ? inputSource.name : item.name
    }

    deinit {
        if let inputObserver { DistributedNotificationCenter.default().removeObserver(inputObserver) }
    }
    @Published private(set) var trusted = AXClient.isTrusted
    @Published var message = ""
    @Published var recording = false
    @Published var login = SMAppService.mainApp.status == .enabled
    @Published var editing = false
    @Published var moving = false
    var iconChanged: (() -> Void)?
    var presentPanel: ((PanelMode) -> Void)?
    var dismissPanel: (() -> Void)?
    var panelFrame: (() -> CGRect?)?
    var panelVisible: Bool { panelFrame?() != nil }
    private var timer: Timer?
    private var closeTimer: Timer?
    private var panelMode: PanelMode?
    private lazy var clicks = MenuBarClicks(model: self)
    private var hoverTask: DispatchWorkItem?
    private var previous: Visibility = .collapsed
    private var initialScan = true
    private var scanNumber = 0
    private var verifyMove: (String, MenuBarSection, Int, Insertion?)?
    private var activationGeneration = 0

    var shortcut: Hotkey.Shortcut? { config.shortcutDisabled == true ? nil : config.shortcut ?? Hotkey.standard }
    var markersOrdered: Bool {
        guard let bounds = engine.dividers.boundaries, let button = engine.dividers.controlItem?.button?.window else { return false }
        return bounds.regular.maxX <= button.frame.minX
    }

    func start() {
        if config.rehideDefaultsApplied != true || config.dotsDefaultApplied != true {
            engine.config.update {
                $0.migrateRehideDefaults()
                $0.migrateDotsDefault()
            }
            config = engine.config.config
        }
        inputObserver = DistributedNotificationCenter.default().addObserver(
            forName: InputSourcePresentation.changed, object: nil, queue: .main
        ) { [weak self] _ in self?.inputSource = .current() }
        clicks.install()
        engine.onScan = { [weak self] in self?.scanned() }
        hotkey.action = { [weak self] in self?.toggle() }
        if !hotkey.register(shortcut) { message = L10n.text("Shortcut in use. Choose another combination.", "快捷键已被占用，请换一个组合。") }
        set(config.expanded == true ? .expanded : .collapsed, remember: false)
        timer = Timer.scheduledTimer(withTimeInterval: 8, repeats: true) { [weak self] _ in self?.engine.rescan() }
    }

    private func scanned() {
        let wasTrusted = trusted
        trusted = AXClient.isTrusted
        if trusted && !wasTrusted { clicks.install() }
        items = engine.items
        scanNumber += 1
        if initialScan {
            Log.info("Hivebar launched (trusted=\(trusted), items=\(items.count), hotkey=\(shortcut?.label ?? "off"))")
            initialScan = false
        }
        if let (id, target, after, insertion) = verifyMove, scanNumber >= after {
            moving = false; verifyMove = nil
            let row = items.filter { section($0) == target }.map(\.id)
            let ordered = insertion?.verified(id, in: row) ?? (target != .shown || row.first == id)
            if let item = items.first(where: { $0.id == id }), let frame = item.frame,
               engine.dividers.boundaries?.section(at: frame.midX) == target, ordered,
               target != .shown || frame.midX > (engine.dividers.controlItem.button?.window?.frame.maxX ?? .infinity) {
                message = L10n.text("Updated the order in \(target.displayName).", "已更新「\(target.displayName)」的排列。")
            } else { message = Self.manual }
        }
    }

    func section(_ item: MenuBarItemModel) -> MenuBarSection { engine.sections[item.id] ?? .shown }

    func change(_ edit: (inout AppConfig) -> Void) {
        engine.config.update(edit)
        config = engine.config.config
        iconChanged?()
        scheduleClose()
    }

    func set(_ next: Visibility, remember: Bool = true, editing: Bool = false) {
        activationGeneration += 1
        dismissPanel?()
        panelMode = nil
        self.editing = editing
        state = next
        engine.set(next, remember: remember)
        config = engine.config.config
        iconChanged?()
        scheduleClose()
        Log.info("visibility=\(next.rawValue)")
    }

    func toggle() {
        if panelVisible { set(.collapsed); return }
        if config.usePanel == true && state == .collapsed { showPanel(search: false) }
        else { set(state.toggled) }
    }

    func showPanel(search: Bool) { openPanel(search ? .search : .hidden) }
    func showAllHidden() { openPanel(.allHidden) }

    private func openPanel(_ mode: PanelMode) {
        inputSource = .current()
        activationGeneration += 1
        engine.rescan()
        panelMode = mode
        presentPanel?(mode)
        iconChanged?()
        scheduleClose()
    }

    func beginEditing() {
        if editing { return }
        previous = state
        set(.all, remember: false, editing: true)
        message = ""
    }

    func endEditing() {
        if editing { message = ""; set(previous, remember: false) }
    }

    private var pointerInside: Bool {
        let point = NSEvent.mouseLocation
        if let frame = panelFrame?(), frame.insetBy(dx: 0, dy: -7).contains(point) { return true }
        guard let window = engine.dividers.controlItem.button?.window, let screen = window.screen else { return false }
        return screen.frame.contains(point) && point.y >= window.frame.minY
    }

    private func scheduleClose() {
        closeTimer?.invalidate()
        closeTimer = nil
        guard !editing, state != .collapsed || panelVisible else { return }
        // Never time out a search while the user is entering text.
        if panelMode == .search && panelVisible && state == .collapsed { return }
        var lifetime = RevealLifetime(start: ProcessInfo.processInfo.systemUptime,
                                      seconds: config.autoRehideSeconds, inside: pointerInside)
        let timer = Timer(timeInterval: 0.08, repeats: true) { [weak self] timer in
            guard let self, !self.editing, self.state != .collapsed || self.panelVisible else {
                timer.invalidate(); return
            }
            if self.panelMode == .search && self.panelVisible { return }
            if lifetime.shouldClose(now: ProcessInfo.processInfo.systemUptime, inside: self.pointerInside) {
                self.set(.collapsed)
            }
        }
        closeTimer = timer
        RunLoop.main.add(timer, forMode: .common)
    }

    func hover(_ entered: Bool) {
        hoverTask?.cancel()
        guard entered else { return }
        let job = DispatchWorkItem { [weak self] in
            guard let self, self.config.hoverToReveal == true, self.state == .collapsed,
                  !self.panelVisible else { return }
            self.toggle()
        }
        hoverTask = job
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.45, execute: job)
    }

    func installShortcut(_ value: Hotkey.Shortcut?) {
        if hotkey.register(value) {
            change { $0.shortcut = value; $0.shortcutDisabled = value == nil }
            message = ""
        } else {
            _ = hotkey.register(shortcut)
            message = L10n.text("Shortcut in use. Your previous setting was kept.", "该快捷键已被占用，保留原设置。")
        }
    }

    func record() {
        recording = true
        hotkey.record { [weak self] key in
            self?.recording = false
            if let key { self?.installShortcut(key) }
        }
    }

    func setLogin(_ enabled: Bool) {
        let service = SMAppService.mainApp
        do {
            if enabled { try service.register() } else { try service.unregister() }
            message = service.status == .requiresApproval ? L10n.text("Allow Hivebar in System Settings → Login Items.", "请在系统设置的「登录项与扩展」中允许 Hivebar。") : ""
        } catch { message = L10n.text("Could not update login item: \(error.localizedDescription)", "更改登录项失败：\(error.localizedDescription)") }
        login = service.status == .enabled
    }

    func activate(_ item: MenuBarItemModel) {
        guard !moving, !editing else { return }
        message = ""
        let zone = section(item)
        let reveal: Visibility = zone == .alwaysHidden ? .all : (zone == .hidden ? .expanded : state)
        set(reveal, remember: false)
        let generation = activationGeneration
        let single = items.filter { $0.pid == item.pid }.count == 1
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { [weak self] in
            guard let self, self.activationGeneration == generation,
                  let row = self.engine.dividers.controlItem.button?.window?.frame else { return }
            if ItemActivation.click(item, row: row, singleItem: single) { return }
            DispatchQueue.global(qos: .userInitiated).async {
                guard !ItemActivation.accessibilityAction(item) else { return }
                DispatchQueue.main.async { [weak self] in
                    guard let self, self.activationGeneration == generation else { return }
                    self.message = L10n.text("Could not open \(item.appName). Check for icons behind the notch.", "未能打开 \(item.appName) 的菜单，请检查图标是否被刘海遮挡。")
                    NSSound.beep()
                }
            }
        }
    }

    static let manual = L10n.text("Move not confirmed. The icon may be obstructed or locked. Try ⌘-dragging it in the menu bar.", "无法确认新位置。图标可能被刘海遮挡，或系统不允许移动。可按住 ⌘ 拖动顶部原图标。")

    func move(_ id: String, to target: MenuBarSection, insertion: Insertion? = nil) {
        guard editing, !moving, let item = items.first(where: { $0.id == id }),
              insertion != nil || section(item) != target || target == .shown else { return }
        moving = true; message = L10n.text("Moving menu bar item…", "正在调整菜单栏…")
        // Finish the SwiftUI drag session before posting a separate ⌘-drag.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.18) { [weak self] in
            guard let self else { return }
            guard self.editing, self.markersOrdered, let bounds = self.engine.dividers.boundaries,
                  let control = self.engine.dividers.controlItem.button?.window?.frame,
                  var point = ItemMover.destination(target, bounds: bounds, control: control, item: item) else {
                self.moving = false; self.message = Self.manual; return
            }
            let anchor = insertion.flatMap { drop in self.items.first { $0.id == drop.anchor } }
            if let insertion {
                guard let anchor, self.section(anchor) == target, let frame = anchor.frame else {
                    self.moving = false; self.message = Self.manual; return
                }
                point.x = insertion.destination(in: frame)
            }
            ItemMover.move(item, to: point, control: control, anchor: anchor, insertion: insertion) { [weak self] in
                guard let self else { return }
                self.verifyMove = (id, target, self.scanNumber + 1, insertion)
                self.engine.rescanAfterMove()
            }
        }
    }
}
