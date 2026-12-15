import SwiftUI
import HivebarCore

private struct IconFrames: PreferenceKey {
    static let defaultValue: [String: CGRect] = [:]
    static func reduce(value: inout [String: CGRect], nextValue: () -> [String: CGRect]) {
        value.merge(nextValue(), uniquingKeysWith: { _, next in next })
    }
}

final class SettingsWindow: NSObject, NSWindowDelegate {
    private let model: BarModel
    private var window: NSWindow?
    init(_ model: BarModel) { self.model = model }

    func show() {
        if window == nil {
            let w = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 700, height: 520), styleMask: [.titled, .closable, .miniaturizable], backing: .buffered, defer: false)
            w.isReleasedWhenClosed = false
            w.title = L10n.text("Hivebar Settings", "Hivebar 设置")
            w.contentView = NSHostingView(rootView: SettingsView(model: model))
            w.delegate = self
            w.center()
            window = w
        }
        model.engine.rescan()
        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
    }
    func windowWillClose(_ notification: Notification) {
        model.endEditing()
        model.hotkey.stopRecording(); model.recording = false
        window = nil
    }
}

struct ItemIcon: View {
    let item: MenuBarItemModel
    let source: InputSourcePresentation
    var body: some View {
        if item.isInputMenu {
            Group {
                if let icon = source.icon {
                    Image(nsImage: icon).resizable().scaledToFit()
                } else if let badge = source.badge {
                    Text(badge).font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(Color(nsColor: .windowBackgroundColor))
                        .frame(width: 24, height: 18)
                        .background(Color.primary, in: RoundedRectangle(cornerRadius: 4))
                } else {
                    Image(systemName: "keyboard").font(.system(size: 18))
                }
            }.frame(width: 26, height: 26).accessibilityLabel(source.name)
        } else if let extra = item.systemExtra {
            Image(systemName: extra.symbol).font(.system(size: 18, weight: .medium))
                .frame(width: 26, height: 26).accessibilityLabel(extra.name)
        } else if let image = NSRunningApplication(processIdentifier: item.pid)?.icon {
            Image(nsImage: image).resizable().scaledToFit().frame(width: 26, height: 26)
        } else { Image(systemName: "app.dashed").frame(width: 26, height: 26) }
    }
}

private struct SettingsView: View {
    @ObservedObject var model: BarModel
    @State private var page = 0
    @State private var target: MenuBarSection?
    @State private var slot = 0
    @State private var frames: [String: CGRect] = [:]
    @GestureState private var dragPoint: CGPoint?
    @State private var dragged: MenuBarItemModel?

    private func dragIcon(_ item: MenuBarItemModel) -> some Gesture {
        DragGesture(minimumDistance: 4, coordinateSpace: .named("layout"))
            .updating($dragPoint) { value, point, _ in point = value.location }
            .onChanged { value in
                guard model.editing, !model.moving else { return }
                dragged = item
                target = MenuBarSection.allCases.first { frames[$0.rawValue]?.contains(value.location) == true }
                let row = model.items.filter { model.section($0) == target }
                slot = row.firstIndex { (frames[$0.id]?.midX ?? .infinity) > value.location.x } ?? row.count
            }
            .onEnded { value in
                defer { target = nil; dragged = nil }
                guard model.editing, !model.moving,
                      let target = MenuBarSection.allCases.first(where: { frames[$0.rawValue]?.contains(value.location) == true }) else { return }
                let row = model.items.filter { model.section($0) == target }.map(\.id)
                guard row.allSatisfy({ frames[$0] != nil }) else { model.engine.rescan(); return }
                let finalSlot = row.firstIndex { (frames[$0]?.midX ?? .infinity) > value.location.x } ?? row.count
                let insertion = Insertion.at(slot: finalSlot, in: row, moving: item.id)
                guard insertion != nil || row.isEmpty else { return }
                model.move(item.id, to: target, insertion: insertion)
            }
    }
    private let pages = [(L10n.text("Layout", "菜单栏布局"), "menubar.rectangle"), (L10n.text("General", "通用"), "gearshape"), (L10n.text("Shortcut", "快捷键"), "command"), (L10n.text("Icon", "图标"), "paintbrush"), (L10n.text("About", "关于"), "info.circle")]

    var body: some View {
        HStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 6) {
                HStack { Image(systemName: "hexagon.fill").foregroundStyle(.orange); Text("Hivebar").bold() }
                    .font(.title2).padding(.horizontal, 10).padding(.vertical, 14)
                ForEach(pages.indices, id: \.self) { index in
                    Button {
                        if page != index {
                            model.endEditing(); model.hotkey.stopRecording(); model.recording = false
                            page = index; model.message = ""
                        }
                    } label: {
                        Label(pages[index].0, systemImage: pages[index].1)
                            .frame(maxWidth: .infinity, alignment: .leading).padding(9)
                            .background(page == index ? Color.accentColor.opacity(0.18) : .clear, in: RoundedRectangle(cornerRadius: 7))
                            .contentShape(Rectangle())
                    }.buttonStyle(.plain)
                }
                Spacer()
                Label(model.trusted ? L10n.text("Access granted", "辅助功能已授权") : L10n.text("Access needed", "需要辅助功能权限"), systemImage: model.trusted ? "checkmark.circle.fill" : "exclamationmark.circle")
                    .font(.caption).foregroundStyle(.secondary).padding(8)
            }.padding(12).frame(width: 165).background(.thinMaterial)
            Divider()
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Text(pages[page].0).font(.title2.bold())
                    Spacer()
                    if page == 0 {
                        Button { model.engine.rescan() } label: { Image(systemName: "arrow.clockwise") }.help(L10n.text("Refresh", "刷新"))
                        Button(model.editing ? L10n.text("Done", "完成调整") : L10n.text("Edit Layout", "调整分区")) {
                            if model.editing { model.endEditing() } else { model.beginEditing() }
                        }.buttonStyle(.borderedProminent).disabled(model.moving)
                    }
                }
                if !model.trusted {
                    Text(L10n.text("Hivebar uses Accessibility to find, click and move menu bar items. Grant access, then refresh. Right-click the three dots to return here.", "Hivebar 需要辅助功能权限来识别、点击和移动菜单栏图标。授权后请刷新，右键菜单栏三点可回到这里。"))
                        .fixedSize(horizontal: false, vertical: true)
                    Button(L10n.text("Allow Accessibility in System Settings", "打开系统设置，允许 Hivebar 访问辅助功能")) {
                        AXClient.promptForTrust()
                        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") { NSWorkspace.shared.open(url) }
                    }
                }
                switch page {
                case 0: if model.trusted { layout }
                case 1: general
                case 2: shortcuts
                case 3: icons
                default: about
                }
                Spacer(minLength: 0)
                if !model.message.isEmpty { Text(model.message).foregroundStyle(.secondary).font(.callout).fixedSize(horizontal: false, vertical: true) }
            }.padding(24).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }.frame(width: 700, height: 520)
    }

    private var layout: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(model.editing ? L10n.text("Drag to the blue line to reorder, or right-click to change sections.", "拖到蓝色插入线处调整顺序，或右键选择分区。") : L10n.text("Choose Edit Layout to move icons within or between sections.", "点击「调整分区」拖动图标，调整分区和排列顺序。"))
                .foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            if model.editing && !model.markersOrdered {
                Text(L10n.text("Layout unavailable. Refresh in a moment.", "分区位置尚未就绪，请稍后刷新。")) .foregroundStyle(.orange)
            }
            ForEach(MenuBarSection.allCases, id: \.self) { section in
                let group = model.items.filter { model.section($0) == section }
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text(section.displayName).fontWeight(.semibold)
                        Text("\(group.count)").foregroundStyle(.secondary).monospacedDigit()
                        Spacer()
                        Text(section == .shown ? L10n.text("Right of Hivebar", "Hivebar 右侧") : (section == .hidden ? L10n.text("Visible on reveal", "展开时显示") : L10n.text("Only with Show All", "仅全部显示时可见")))
                            .foregroundStyle(.secondary).font(.caption)
                    }
                    if group.isEmpty {
                        Text(model.editing ? L10n.text("Drop icons here", "拖放图标到这里") : L10n.text("No items", "暂无图标")).font(.callout).foregroundStyle(.tertiary).frame(height: 36)
                    } else {
                        ScrollView(.horizontal) {
                            HStack(spacing: 10) {
                                ForEach(group) { item in
                                    ItemIcon(item: item, source: model.inputSource).padding(3).help(model.displayName(item)).accessibilityLabel(model.displayName(item))
                                        .background(GeometryReader { geo in
                                            Color.clear.preference(key: IconFrames.self, value: [item.id: geo.frame(in: .named("layout"))])
                                        })
                                        .overlay(alignment: .leading) {
                                            if target == section && group.firstIndex(of: item) == slot {
                                                Capsule().fill(Color.accentColor).frame(width: 2).offset(x: -5)
                                            }
                                        }
                                        .overlay(alignment: .trailing) {
                                            if target == section && slot == group.count && group.last?.id == item.id {
                                                Capsule().fill(Color.accentColor).frame(width: 2).offset(x: 4)
                                            }
                                        }
                                        .opacity(dragged?.id == item.id && dragPoint != nil ? 0.35 : 1)
                                        .contentShape(Rectangle())
                                        .highPriorityGesture(dragIcon(item), including: model.editing ? .all : .subviews)
                                        .contextMenu {
                                            if section == .shown && item.id != group.first?.id {
                                                Button(L10n.text("Move to start of Shown", "移到显示区最左侧")) { model.move(item.id, to: .shown) }.disabled(!model.editing || model.moving)
                                            }
                                            ForEach(MenuBarSection.allCases.filter { $0 != section }, id: \.self) { zone in
                                                Button(L10n.text("Move to \(zone.displayName)", "移到\(zone.displayName)")) { model.move(item.id, to: zone) }.disabled(!model.editing || model.moving)
                                            }
                                        }
                                }
                            }
                        }.frame(height: 36)
                    }
                }.padding(12).frame(maxWidth: .infinity, alignment: .leading)
                    .background(.background, in: RoundedRectangle(cornerRadius: 9))
                    .overlay(RoundedRectangle(cornerRadius: 9).stroke(target == section ? Color.accentColor : .secondary.opacity(0.18)))
                    .background(GeometryReader { geo in
                        Color.clear.preference(key: IconFrames.self, value: [section.rawValue: geo.frame(in: .named("layout"))])
                    })
            }
            HStack {
                Button(model.state == .collapsed ? L10n.text("Reveal Hidden", "展开隐藏区") : L10n.text("Collapse Hidden", "收起隐藏区")) { model.set(model.state.toggled) }
                Button(L10n.text("Open Strip", "打开副栏")) { model.showPanel(search: false) }
                Button(L10n.text("Search…", "搜索…")) { model.showPanel(search: true) }
            }.disabled(model.editing)
        }
        .coordinateSpace(name: "layout")
        .onPreferenceChange(IconFrames.self) { frames = $0 }
        .overlay(alignment: .topLeading) {
            if let dragged, let dragPoint {
                ItemIcon(item: dragged, source: model.inputSource).shadow(radius: 3).position(dragPoint).allowsHitTesting(false)
            }
        }
    }

    private var about: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Image(nsImage: NSApp.applicationIconImage).resizable().frame(width: 64, height: 64)
                VStack(alignment: .leading) {
                    Text("Hivebar").font(.title.bold())
                    Text(Bundle.main.object(forInfoDictionaryKey: "HivebarVersion") as? String ?? "Development")
                }
            }
            Text(L10n.text("Click the dots to reveal hidden icons. Right-click for Settings. Use Edit Layout to reorder icons.", "单击三点展开隐藏图标，右键打开设置。选择「调整分区」即可拖动排序。"))
            Link(L10n.text("Project & releases", "项目与版本下载"), destination: URL(string: "https://github.com/ethan30lin/Hivebar")!)
            Link(L10n.text("Report an issue", "反馈问题"), destination: URL(string: "https://github.com/ethan30lin/Hivebar/issues")!)
            Link(L10n.text("Privacy", "隐私说明"), destination: URL(string: "https://github.com/ethan30lin/Hivebar/blob/main/PRIVACY.md")!)
            Link("MIT License", destination: URL(string: "https://github.com/ethan30lin/Hivebar/blob/main/LICENSE")!)
        }
    }

    private var general: some View {
        Form {
            Section(L10n.text("Startup", "启动")) {
                Toggle(L10n.text("Open Hivebar at login", "登录时启动 Hivebar"), isOn: Binding(get: { model.login }, set: model.setLogin))
            }
            Section(L10n.text("Reveal", "展开方式")) {
                Toggle(L10n.text("Open hidden items in a strip on click", "单击时用副栏显示隐藏图标"), isOn: Binding(get: { model.config.usePanel == true }, set: { v in model.change { $0.usePanel = v } }))
                Toggle(L10n.text("Reveal on hover", "悬停在 Hivebar 图标上时展开"), isOn: Binding(get: { model.config.hoverToReveal == true }, set: { v in model.change { $0.hoverToReveal = v } }))
                Text(L10n.text("Double-click empty space just left of Hivebar to see both hidden sections.", "双击 Hivebar 左侧空白处，可在副栏查看隐藏和始终隐藏的图标。"))
                    .font(.callout).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                Picker(L10n.text("Auto-hide", "定时收起"), selection: Binding(get: { model.config.autoRehideSeconds }, set: { v in model.change { $0.autoRehideSeconds = v } })) {
                    Text(L10n.text("No timer", "不计时")).tag(0.0)
                    ForEach([3, 5, 10, 15, 30, 60], id: \.self) { n in Text(L10n.text("After \(n) seconds", "\(n) 秒后")).tag(Double(n)) }
                }
                Text(L10n.text("Leaving for 2 seconds hides the items. Returning cancels this delay, not the timer.", "鼠标移出菜单栏和副栏 2 秒后收起，移回可取消。定时收起仍按原时间生效。"))
                    .font(.caption).foregroundStyle(.secondary)
            }
            Section(L10n.text("Configuration", "配置")) {
                Button(L10n.text("Show configuration in Finder", "在访达中显示配置文件")) {
                    let store = model.engine.config
                    if !FileManager.default.fileExists(atPath: store.fileURLForUser.path) { store.save() }
                    NSWorkspace.shared.activateFileViewerSelecting([store.fileURLForUser])
                }
            }
        }.formStyle(.grouped)
    }

    private var shortcuts: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text(L10n.text("Toggle hidden items or strip", "切换隐藏区或副栏"))
                Spacer()
                Button(model.recording ? L10n.text("Press keys…", "等待按键…") : model.shortcut?.label ?? L10n.text("Record shortcut", "录制快捷键")) { model.record() }
                Button(L10n.text("Clear", "清除")) { model.installShortcut(nil) }.disabled(model.recording)
            }
            Text(L10n.text("Click the shortcut, then press a letter or number with ⌘, ⌥ or ⌃. Press Esc to cancel.", "点击快捷键后，按住 ⌘、⌥ 或 ⌃ 中至少一个，再按字母或数字。按 Esc 取消。"))
                .foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            Button(L10n.text("Restore default ⌃⌥H", "恢复默认 ⌃⌥H")) { model.installShortcut(Hotkey.standard) }.disabled(model.recording)
        }
    }

    private var icons: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(L10n.text("Choose how Hivebar looks in the menu bar.", "选择 Hivebar 在菜单栏中显示的图标。")) .foregroundStyle(.secondary)
            Button { model.change { $0.iconKind = .dots; $0.iconText = "" } } label: {
                HStack(spacing: 10) {
                    Image(nsImage: StatusItemController.dots(hollow: false))
                    Text(L10n.text("Collapsed", "收起"))
                    Image(nsImage: StatusItemController.dots(hollow: true))
                    Text(L10n.text("Expanded", "展开"))
                    if model.config.iconKind == .dots { Image(systemName: "checkmark").foregroundStyle(Color.accentColor) }
                }.padding(.vertical, 4)
            }.help(L10n.text("Dynamic dots (default)", "动态三点（默认）"))
            HStack {
                ForEach(["🐝", "🍯", "🌿", "⭐️"], id: \.self) { glyph in
                    Button(glyph) { model.change { $0.iconKind = .emoji; $0.iconText = glyph } }.font(.title2)
                }
                ForEach(["hexagon", "ellipsis.circle", "chevron.left", "square.grid.2x2"], id: \.self) { name in
                    Button { model.change { $0.iconKind = .sfSymbol; $0.iconText = name } } label: { Image(systemName: name) }
                }
            }
            TextField(L10n.text("Custom text or emoji (up to 5 characters)", "自定义文字或表情（最多 5 个字符）"), text: Binding(get: { model.config.iconKind == .text ? model.config.iconText : "" }, set: { value in
                model.change { $0.iconKind = .text; $0.iconText = String(value.prefix(5)) }
            }))
        }
    }
}
