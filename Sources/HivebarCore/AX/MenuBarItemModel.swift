// MenuBarItemModel — one status item observed via Accessibility.

import ApplicationServices
import Foundation

public final class MenuBarItemModel: Identifiable {
    public let pid: pid_t
    public let bundleId: String
    public let appName: String
    public let role: String
    public let title: String
    public let identifier: String
    public let position: CGPoint?
    public let size: CGSize?
    /// Live AX reference — used to move/press/resize the item.
    public let element: AXUIElement

    public var id: String { stableKey }

    public var frame: CGRect? {
        guard let position, let size else { return nil }
        return CGRect(origin: position, size: size)
    }

    /// True when the item has been pushed off the visible row.
    public var isOffscreen: Bool {
        guard let x = position?.x else { return false }
        return x < -5
    }

    public let ordinal: Int
    // ControlCenter owns separate menu extras. Its app icon is not the icon of each extra.
    public var systemExtra: (name: String, symbol: String)? {
        switch identifier.lowercased() {
        case "com.apple.menuextra.clock": return (L10n.text("Clock", "时钟"), "clock")
        case "com.apple.menuextra.wifi": return ("Wi-Fi", "wifi")
        case "com.apple.menuextra.controlcenter": return (L10n.text("Control Center", "控制中心"), "switch.2")
        case "com.apple.menuextra.battery": return (L10n.text("Battery", "电池"), "battery.100")
        case "com.apple.menuextra.now-playing": return (L10n.text("Now Playing", "播放中"), "play.circle")
        case "com.apple.menuextra.sound": return (L10n.text("Sound", "声音"), "speaker.wave.2")
        case "com.apple.menuextra.bluetooth": return (L10n.text("Bluetooth", "蓝牙"), "dot.radiowaves.left.and.right")
        case "com.apple.menuextra.display": return (L10n.text("Display", "显示器"), "display")
        case "com.apple.menuextra.focusmode": return (L10n.text("Focus", "专注模式"), "moon")
        case "com.apple.menuextra.airdrop": return (L10n.text("AirDrop", "隔空投送"), "airplayaudio")
        case "com.apple.menuextra.screen-mirroring": return (L10n.text("Screen Mirroring", "屏幕镜像"), "rectangle.on.rectangle")
        default: return nil
        }
    }
    public var isInputMenu: Bool { bundleId == "com.apple.TextInputMenuAgent" }
    public var name: String {
        if isInputMenu { return L10n.text("Input Source", "输入法") }
        if let systemExtra { return systemExtra.name }
        return title.isEmpty || title == appName ? appName : "\(appName) · \(title)"
    }
    // Prefer identifiers to titles (which can contain changing status text).
    public var stableKey: String {
        // Itsycal's AXTitle contains the current date and time, not a persistent ID.
        let fallback = bundleId == "com.mowglii.ItsycalApp" ? "" : title
        return "\(bundleId)|\(identifier.isEmpty ? fallback : identifier)|\(ordinal)"
    }

    public init(
        pid: pid_t,
        bundleId: String,
        appName: String,
        role: String,
        title: String,
        identifier: String,
        position: CGPoint?,
        size: CGSize?,
        element: AXUIElement,
        ordinal: Int = 0
    ) {
        self.ordinal = ordinal
        self.pid = pid
        self.bundleId = bundleId
        self.appName = appName
        self.role = role
        self.title = title
        self.identifier = identifier
        self.position = position
        self.size = size
        self.element = element
    }
}

extension MenuBarItemModel: Hashable {
    public static func == (lhs: MenuBarItemModel, rhs: MenuBarItemModel) -> Bool {
        lhs.stableKey == rhs.stableKey
    }

    public func hash(into hasher: inout Hasher) {
        hasher.combine(stableKey)
    }
}

/// The three sections a menu bar item can belong to.
public enum MenuBarSection: String, Codable, CaseIterable {
    case shown
    case hidden
    case alwaysHidden

    public var displayName: String {
        switch self {
        case .shown: return L10n.text("Shown", "显示")
        case .hidden: return L10n.text("Hidden", "隐藏")
        case .alwaysHidden: return L10n.text("Always Hidden", "始终隐藏")
        }
    }
}
