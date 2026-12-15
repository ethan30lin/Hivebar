// MenuBarScanner — enumerate status items of all running apps via AX.

import AppKit
import ApplicationServices

public enum MenuBarScanner {

    /// All apps that may own status items (regular + accessory/agent apps).
    public static func candidateApps() -> [NSRunningApplication] {
        NSWorkspace.shared.runningApplications.filter {
            $0.activationPolicy == .regular || $0.activationPolicy == .accessory
        }
    }

    /// Enumerate every menu bar status item visible to Accessibility.
    public static func scan() -> [MenuBarItemModel] {
        var results: [MenuBarItemModel] = []
        for app in candidateApps() {
            results.append(contentsOf: items(for: app))
        }
        // Right-to-left: rightmost item first (natural menu bar reading order)
        results.sort { ($0.position?.x ?? 0) > ($1.position?.x ?? 0) }
        return results
    }

    /// Items owned by a single app.
    public static func items(for app: NSRunningApplication) -> [MenuBarItemModel] {
        let pid = app.processIdentifier
        let appEl = AXUIElementCreateApplication(pid)
        AXUIElementSetMessagingTimeout(appEl, 0.25)
        let bundleId = app.bundleIdentifier ?? "pid-\(pid)"
        let appName = app.localizedName ?? "pid \(pid)"

        // Status items live in the "extras" menu bar (right side).
        // The regular AXMenuBar holds app menus (left side) — exclude it.
        guard let extras = AXClient.attribute(appEl, kAXExtrasMenuBarAttribute) else { return [] }
        // swiftlint:disable:next force_cast
        guard CFGetTypeID(extras) == AXUIElementGetTypeID() else { return [] }
        let root = extras as! AXUIElement
        AXUIElementSetMessagingTimeout(root, 0.25)
        var results: [MenuBarItemModel] = []
        var counts: [String: Int] = [:]
        for child in AXClient.children(root) {
            AXUIElementSetMessagingTimeout(child, 0.25)
            let role = AXClient.string(child, kAXRoleAttribute) ?? "?"
            let isStatusRole =
                role == "AXMenuBarItem" || role == "AXMenuExtra" || role == "AXButton"
            guard isStatusRole else { continue }

            let title = AXClient.string(child, kAXTitleAttribute) ?? ""
            let ident = AXClient.string(child, "AXIdentifier") ?? ""
            let pos = AXClient.point(child, kAXPositionAttribute)
            let sz = AXClient.size(child, kAXSizeAttribute)

            // Filter out non-status noise:
            //  - the Apple menu entry ("Apple")
            //  - zero-size placeholder entries
            //  - full-height (37pt) app-menu rows that leak in
            if title == "Apple" { continue }
            if let sz, sz.width <= 0 || sz.height <= 0 { continue }
            if let sz, sz.height > 30 { continue } // app menus are 37pt tall

            let key = ident.isEmpty ? title : ident
            let ordinal = counts[key, default: 0]
            counts[key] = ordinal + 1
            results.append(MenuBarItemModel(
                pid: pid,
                bundleId: bundleId,
                appName: appName,
                role: role,
                title: title,
                identifier: ident,
                position: pos,
                size: sz,
                element: child, ordinal: ordinal
            ))
        }
        return results
    }
}
