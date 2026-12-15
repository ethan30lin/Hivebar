import AppKit

/// The last state is temporary: it also reveals the normally inaccessible section.
public enum Visibility: String, Codable, CaseIterable {
    case collapsed, expanded, all

    public var toggled: Self { self == .collapsed ? .expanded : .collapsed }
    public var label: String {
        switch self {
        case .collapsed: return L10n.text("Collapsed", "已收起")
        case .expanded: return L10n.text("Expanded", "已展开")
        case .all: return L10n.text("Show All", "全部显示")
        }
    }
    public func lengths(_ config: AppConfig) -> (regular: CGFloat, permanent: CGFloat) {
        (self == .collapsed ? config.inflatedLength : 0,
         self == .all ? 0 : config.inflatedLength)
    }
}

public struct SectionBoundaries {
    public let regular: CGRect
    public let permanent: CGRect

    public init?(regular: CGRect?, permanent: CGRect?) {
        guard let regular, let permanent, regular.height > 0, permanent.height > 0,
              permanent.maxX <= regular.minX else { return nil }
        self.regular = regular
        self.permanent = permanent
    }

    // Compare in screen coordinates, not against x=0 (displays may be to the left).
    public func section(at x: CGFloat) -> MenuBarSection? {
        if x < permanent.minX { return .alwaysHidden }
        if x > regular.maxX { return .shown }
        if x > permanent.maxX && x < regular.minX { return .hidden }
        return nil
    }
}

public final class DividerController {
    public private(set) var controlItem: NSStatusItem!
    public private(set) var hiddenDivider: NSStatusItem!
    public private(set) var alwaysHiddenDivider: NSStatusItem!
    public private(set) var visibility: Visibility = .all
    private let config: ConfigStore

    public init(config: ConfigStore = .shared) { self.config = config }

    public func install() {
        // Seed only our own placement hints. AppKit's saved positions from ⌘-drag
        // take precedence. The leftmost fallback can be behind the camera housing.
        let rightWidth = NSScreen.screens.first?.auxiliaryTopRightArea?.width ?? 720
        let offset = Int(rightWidth * 0.58) + 46
        Self.configurePositions(in: .standard, offset: offset)
        controlItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        controlItem.autosaveName = "dev.ethan.hivebar.control"
        hiddenDivider = boundary("hiddenDivider")
        alwaysHiddenDivider = boundary("alwaysHiddenDivider")
    }

    // Preferred positions are distances from the right edge, not item widths.
    // Leave no insertion slot between the divider and the control. Only migrate
    // the old default pair; don't overwrite a layout the user has rearranged.
    static func configurePositions(in defaults: UserDefaults, offset: Int) {
        let prefix = "NSStatusItem Preferred Position dev.ethan.hivebar."
        let control = prefix + "control"
        let regular = prefix + "hiddenDivider"
        let oldControl = defaults.integer(forKey: control)
        let savedBoundary = defaults.integer(forKey: regular)
        if oldControl > 0 && savedBoundary - oldControl == 46 {
            defaults.set(savedBoundary - 1, forKey: control)
        }
        defaults.register(defaults: [
            control: offset - 1,
            regular: offset,
            prefix + "alwaysHiddenDivider": 10000
        ])
    }

    private func boundary(_ name: String) -> NSStatusItem {
        let item = NSStatusBar.system.statusItem(withLength: 0)
        item.autosaveName = "dev.ethan.hivebar." + name
        return item
    }

    // AppKit adds its own horizontal padding even to a zero-length item.
    // Remove only the width padding on our two empty boundary views. Keep
    // them in the bar so the system still remembers the actual section order.
    private func apply(_ length: CGFloat, to item: NSStatusItem) {
        // WindowServer stops tracking a 0×0 window when its neighbours move.
        // Preserve a one-point hit boundary, not the standard 16-point padding.
        item.length = max(1, length)
        guard let view = item.button?.window?.contentView else { return }
        for constraint in view.constraints where constraint.firstItem === view &&
            constraint.firstAttribute == .width && constraint.secondAttribute == .width &&
            constraint.relation == .equal && constraint.multiplier == 1 && constraint.constant > 0 {
            constraint.constant = 0
        }
        view.layoutSubtreeIfNeeded()
    }

    public func set(_ state: Visibility) {
        visibility = state
        let lengths = state.lengths(config.config)
        apply(lengths.permanent, to: alwaysHiddenDivider)
        apply(lengths.regular, to: hiddenDivider)
    }

    public var boundaries: SectionBoundaries? {
        SectionBoundaries(regular: hiddenDivider?.button?.window?.frame,
                          permanent: alwaysHiddenDivider?.button?.window?.frame)
    }
}
