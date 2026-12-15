import AppKit

/// All published state and AppKit geometry live on the main thread. AX queries
/// run serially off the UI thread; discard scans that straddle layout changes.
public final class LayoutEngine {
    public let dividers: DividerController
    public let config: ConfigStore
    public private(set) var items: [MenuBarItemModel] = []
    public private(set) var sections: [String: MenuBarSection] = [:]
    public var onScan: (() -> Void)?
    private let queue = DispatchQueue(label: "dev.ethan.hivebar.scan", qos: .utility)
    private var generation = 0
    private var scanning = false
    private var pending = false
    private var refresh: DispatchWorkItem?

    public init(config: ConfigStore = .shared) {
        self.config = config
        self.dividers = DividerController(config: config)
    }

    public func rescan() {
        guard !scanning else { pending = true; return }
        guard AXClient.isTrusted else {
            items = []; sections = [:]; onScan?(); return
        }
        scanning = true
        let version = generation
        let apps = MenuBarScanner.candidateApps().filter {
            $0.bundleIdentifier != HivebarCoreInfo.bundleId
        }
        queue.async { [weak self] in
            var seen = Set<String>()
            let found = apps.flatMap { MenuBarScanner.items(for: $0) }
                .filter { seen.insert($0.id).inserted }
            let windows = StatusWindow.snapshot()
            DispatchQueue.main.async {
                guard let self else { return }
                self.scanning = false
                if version == self.generation {
                    var row = self.dividers.controlItem.button?.window?.frame ?? .zero
                    row.origin.y = (NSScreen.screens.first?.frame.maxY ?? 0) - row.maxY
                    self.accept(StatusWindow.resolve(found, windows: windows, row: row))
                }
                if self.pending { self.pending = false; self.rescan() }
            }
        }
    }

    private func accept(_ found: [MenuBarItemModel]) {
        items = found
        let bounds = dividers.boundaries
        var next: [String: MenuBarSection] = [:]
        for item in items {
            let measured = item.frame.flatMap { bounds?.section(at: $0.midX) }
            next[item.id] = measured ?? sections[item.id] ?? config.config.sectionAssignments[item.id] ?? .shown
        }
        sections = next
        // Only persist verified placements, never a requested but unsuccessful move.
        if dividers.visibility == .all, let bounds,
           bounds.regular.width < 100, bounds.permanent.width < 100 {
            var saved = config.config.sectionAssignments
            for item in items {
                guard let x = item.frame?.midX, let section = bounds.section(at: x) else { continue }
                saved[item.id] = section == .shown ? nil : section
            }
            if saved != config.config.sectionAssignments { config.update { $0.sectionAssignments = saved } }
        }
        onScan?()
    }

    /// Do not let a scan started before a drag verify the new placement.
    public func rescanAfterMove() {
        generation += 1
        rescan()
    }

    public func set(_ state: Visibility, remember: Bool = true) {
        generation += 1
        dividers.set(state)
        if remember && state != .all && config.config.expanded != (state == .expanded) {
            config.update { $0.expanded = state == .expanded }
        }
        refresh?.cancel()
        let job = DispatchWorkItem { [weak self] in self?.rescan() }
        refresh = job
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35, execute: job)
    }
}
