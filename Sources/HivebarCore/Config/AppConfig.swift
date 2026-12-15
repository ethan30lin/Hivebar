// AppConfig — persisted user settings for Hivebar.

import Foundation

public struct AppConfig: Codable, Equatable {
    /// Menu bar section assigned to each item (by stableKey). Items not listed
    /// fall back to their physical position relative to the dividers.
    public var sectionAssignments: [String: MenuBarSection]

    /// Length used when a divider is "inflated" to push items off screen.
    /// macOS clamps status item length to ~5002pt in practice.
    public var inflatedLength: CGFloat

    /// Length used when a divider is collapsed (items visible).
    public var collapsedLength: CGFloat

    /// Own status item appearance.
    public var iconKind: IconKind
    public var iconText: String

    // Optional fields keep the first version's JSON readable.
    public var expanded: Bool?
    public var hoverToReveal: Bool?
    public var usePanel: Bool?
    public var shortcut: Shortcut?
    public var shortcutDisabled: Bool?

    public struct Shortcut: Codable, Equatable {
        public let key: UInt32
        public let modifiers: UInt32
        public let label: String
        public init(key: UInt32, modifiers: UInt32, label: String) {
            self.key = key
            self.modifiers = modifiers
            self.label = label
        }
    }

    /// Migrate the previous untimed default once. A later explicit “从不” stays disabled.
    public var rehideDefaultsApplied: Bool?
    public mutating func migrateRehideDefaults() {
        guard rehideDefaultsApplied != true else { return }
        if autoRehideSeconds == 0 { autoRehideSeconds = 5 }
        rehideDefaultsApplied = true
    }
    public var autoRehideSeconds: Double

    public var dotsDefaultApplied: Bool?
    public mutating func migrateDotsDefault() {
        guard dotsDefaultApplied != true else { return }
        if (iconKind == .sfSymbol && iconText == "ellipsis.circle") || (iconKind == .emoji && iconText == "🐝") {
            iconKind = .dots
            iconText = ""
        }
        dotsDefaultApplied = true
    }

    public enum IconKind: String, Codable {
        case dots
        case emoji
        case sfSymbol
        case text
    }

    public static let `default` = AppConfig(
        sectionAssignments: [:],
        inflatedLength: 5000,
        collapsedLength: 2,
        iconKind: .dots,
        iconText: "",
        autoRehideSeconds: 5
    )

    public init(
        sectionAssignments: [String: MenuBarSection],
        inflatedLength: CGFloat,
        collapsedLength: CGFloat,
        iconKind: IconKind,
        iconText: String,
        autoRehideSeconds: Double
    ) {
        self.sectionAssignments = sectionAssignments
        self.inflatedLength = inflatedLength
        self.collapsedLength = collapsedLength
        self.iconKind = iconKind
        self.iconText = iconText
        self.autoRehideSeconds = autoRehideSeconds
    }
}
