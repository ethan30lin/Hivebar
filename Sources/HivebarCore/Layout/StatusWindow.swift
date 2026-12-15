import AppKit

/// WindowServer keeps a separate status window for each display, including
/// off-screen windows that the divider has pushed away. AX can lag a ⌘-drag.
struct StatusWindow {
    let pid: pid_t
    let frame: CGRect
    let visible: Bool

    static func snapshot() -> [Self] {
        let windows = CGWindowListCopyWindowInfo(.optionAll, kCGNullWindowID) as? [[String: Any]] ?? []
        return windows.compactMap { info in
            guard info[kCGWindowLayer as String] as? Int == NSWindow.Level.statusBar.rawValue,
                  let pid = info[kCGWindowOwnerPID as String] as? pid_t,
                  let bounds = info[kCGWindowBounds as String] as? NSDictionary,
                  let frame = CGRect(dictionaryRepresentation: bounds), frame.width > 0,
                  frame.height > 0, frame.height <= 54 else { return nil }
            return Self(pid: pid, frame: frame, visible: info[kCGWindowIsOnscreen as String] as? Bool == true)
        }
    }

    static func isFrontmost(_ target: Self, at point: CGPoint) -> Bool {
        guard let windows = CGWindowListCopyWindowInfo(.optionOnScreenOnly, kCGNullWindowID) as? [[String: Any]] else { return false }
        for info in windows {
            guard let layer = info[kCGWindowLayer as String] as? Int, layer >= NSWindow.Level.statusBar.rawValue,
                  let value = info[kCGWindowBounds as String] as? NSDictionary,
                  let frame = CGRect(dictionaryRepresentation: value), frame.contains(point) else { continue }
            return layer == NSWindow.Level.statusBar.rawValue && frame == target.frame &&
                info[kCGWindowOwnerPID as String] as? pid_t == target.pid
        }
        return false
    }

    /// Match the exact menu bar row used by our dividers, not the focused screen.
    /// A second display can leave a shorter, stale copy at the same y coordinate.
    static func resolve(_ items: [MenuBarItemModel], windows: [Self], row: CGRect) -> [MenuBarItemModel] {
        let candidates = Dictionary(grouping: windows.filter {
            abs($0.frame.minY - row.minY) < 1 && abs($0.frame.height - row.height) < 1
        }, by: \.pid)
        let owners = Dictionary(grouping: items, by: \.pid)
        return items.map { item in
            guard let choices = candidates[item.pid] else { return item }
            let active = choices.filter(\.visible)
            let match: Self?
            if owners[item.pid]?.count == 1, active.count == 1 {
                match = active.first
            } else if owners[item.pid]?.count == 1, choices.count == 1 {
                match = choices.first
            } else if let ax = item.frame {
                // Multiple extras (e.g. Control Center): never map one icon to
                // another simply because they share a process.
                let nearby = choices.filter { abs($0.frame.midX - ax.midX) < 10 }
                match = nearby.first(where: \.visible) ?? (nearby.count == 1 ? nearby.first : nil)
            } else { match = nil }
            guard let match else { return item }
            return MenuBarItemModel(pid: item.pid, bundleId: item.bundleId, appName: item.appName,
                                    role: item.role, title: item.title, identifier: item.identifier,
                                    position: match.frame.origin, size: match.frame.size,
                                    element: item.element, ordinal: item.ordinal)
        }.sorted { ($0.frame?.midX ?? 0) < ($1.frame?.midX ?? 0) }
    }
}
