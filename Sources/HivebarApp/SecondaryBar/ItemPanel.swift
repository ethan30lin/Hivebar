import SwiftUI
import HivebarCore

enum PanelMode {
    case hidden, allHidden, search

    func includes(_ section: MenuBarSection) -> Bool {
        switch self {
        case .hidden: return section == .hidden
        case .allHidden: return section != .shown
        case .search: return true
        }
    }
}

final class ItemPanel: NSPanel {
    var didDismiss: (() -> Void)?
    override func orderOut(_ sender: Any?) {
        let wasVisible = isVisible
        super.orderOut(sender)
        if wasVisible { didDismiss?() }
    }
    override var canBecomeKey: Bool { true }
    override func cancelOperation(_ sender: Any?) { orderOut(nil) }
    override func resignKey() { super.resignKey(); orderOut(nil) }

    init() {
        super.init(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        isOpaque = false; backgroundColor = .clear; hasShadow = true
        level = .popUpMenu
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        isReleasedWhenClosed = false
        isFloatingPanel = true
        title = L10n.text("Hivebar Strip", "Hivebar 副栏")
    }

    func show(_ model: BarModel, mode: PanelMode) {
        let anchor = model.engine.dividers.controlItem.button?.window
        guard let screen = anchor?.screen ?? NSScreen.main else { return }
        let count = model.items.filter { mode.includes(model.section($0)) }.count
        let columns = max(1, min(12, Int((screen.frame.width - 48) / 70), max(1, count)))
        let rows = max(1, (count + columns - 1) / columns)
        let width = min(screen.frame.width - 32, max(270, CGFloat(columns * 70 + 24)))
        let height = min(screen.frame.height * 0.6, CGFloat(rows * 46 + (rows - 1) * 10 + 12))
        let size = mode == .search ? NSSize(width: min(510, screen.frame.width - 32), height: 326) : NSSize(width: width, height: height)
        let x = min(screen.frame.maxX - size.width - 12, max(screen.frame.minX + 12, (anchor?.frame.midX ?? screen.frame.midX) - size.width / 2))
        let top = screen.frame.maxY - max(NSStatusBar.system.thickness, screen.safeAreaInsets.top, anchor?.frame.height ?? 0) - 6
        contentView = NSHostingView(rootView: PanelContents(model: model, mode: mode, columns: columns).frame(width: size.width, height: size.height))
        setFrame(NSRect(x: x, y: top - size.height, width: size.width, height: size.height), display: true)
        makeKeyAndOrderFront(nil)
    }
}

private struct PanelContents: View {
    @ObservedObject var model: BarModel
    let mode: PanelMode
    let columns: Int
    private var search: Bool { mode == .search }
    @State private var query = ""
    @FocusState private var focused: Bool
    private var results: [MenuBarItemModel] {
        model.items.filter { item in
            if !search { return mode.includes(model.section(item)) }
            return query.isEmpty || item.name.localizedCaseInsensitiveContains(query) || model.displayName(item).localizedCaseInsensitiveContains(query) || item.bundleId.localizedCaseInsensitiveContains(query)
        }
    }
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if search {
                TextField(L10n.text("Search apps or menu bar items", "搜索应用或菜单栏图标"), text: $query).focused($focused).textFieldStyle(.roundedBorder)
                    .onSubmit { if let item = results.first { model.activate(item) } }
                    .onAppear { focused = true }
                if !model.message.isEmpty { Text(model.message).font(.caption).foregroundStyle(.secondary) }
            }
            if results.isEmpty {
                Text(!model.trusted ? L10n.text("Grant Accessibility access first", "请先授权辅助功能") : search ? L10n.text("No matching items", "没有找到匹配图标") : L10n.text("No hidden items. Edit your layout in Settings.", "隐藏区为空。请在设置中调整分区。"))
                    .foregroundStyle(.secondary).frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if search {
                ScrollView {
                    LazyVStack(spacing: 3) {
                        ForEach(results) { item in
                            Button { model.activate(item) } label: {
                                HStack { ItemIcon(item: item, source: model.inputSource); Text(model.displayName(item)).lineLimit(1); Spacer(); Text(model.section(item).displayName).foregroundStyle(.secondary) }
                                    .padding(5).contentShape(Rectangle())
                            }.buttonStyle(.plain)
                        }
                    }
                }
            } else {
                ScrollView(.vertical) {
                    LazyVGrid(columns: Array(repeating: GridItem(.fixed(62), spacing: 8), count: columns), spacing: 10) {
                        ForEach(results) { item in
                            Button { model.activate(item) } label: {
                                VStack(spacing: 2) { ItemIcon(item: item, source: model.inputSource); Text(model.displayName(item)).font(.caption).lineLimit(1) }
                                    .frame(width: 62, height: 46).contentShape(Rectangle())
                            }.buttonStyle(.plain).help(model.displayName(item))
                        }
                    }
                }
            }
        }.padding(.horizontal, 12).padding(.vertical, search ? 12 : 6)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 13))
    }
}
