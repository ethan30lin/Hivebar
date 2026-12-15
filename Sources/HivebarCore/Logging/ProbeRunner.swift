import AppKit

public enum ProbeRunner {
    public struct Report {
        public let beforeCount: Int
        public let duringCount: Int
        public let duringOffscreen: Int
        public let afterCount: Int
        public let lines: [String]
        public var enumerationVerdict: String {
            beforeCount >= 5 ? "PASS (\(beforeCount) items found)" : "Only \(beforeCount) items found"
        }
    }

    public static func dumpLines() -> [String] {
        let items = MenuBarScanner.scan()
        return ["Found \(items.count) menu bar item(s)"] + items.map {
            "\($0.appName) [\($0.bundleId)] \($0.role) \($0.title) \(String(describing: $0.frame))"
        }
    }

    /// Observe our own windows directly: AX titles may be empty even on visible buttons.
    public static func runPushTest() -> Report {
        let before = MenuBarScanner.scan()
        let bar = NSStatusBar.system
        let divider = bar.statusItem(withLength: 18)
        let victim = bar.statusItem(withLength: 26)
        victim.button?.title = "◆"
        defer { bar.removeStatusItem(victim); bar.removeStatusItem(divider) }
        var lines: [String] = []
        func measure(_ label: String) -> CGRect? {
            // NSApp sends the layout events; a nested RunLoop.run alone does not.
            let until = Date().addingTimeInterval(1.2)
            while Date() < until {
                if let event = NSApp.nextEvent(matching: .any, until: Date().addingTimeInterval(0.05), inMode: .default, dequeue: true) {
                    NSApp.sendEvent(event)
                }
                NSApp.updateWindows()
            }
            let test = victim.button?.window?.frame
            let marker = divider.button?.window?.frame
            lines.append("\(label): marker=\(String(describing: marker)) test=\(String(describing: test))")
            return test
        }
        let initial = measure("before")
        divider.length = 5000
        let shifted = measure("during")
        let during = MenuBarScanner.scan()
        divider.length = 18
        let restored = measure("after")
        func visible(_ rect: CGRect) -> Bool { NSScreen.screens.contains { $0.frame.intersects(rect) } }
        if let initial, let shifted, let restored, visible(initial), !visible(shifted), visible(restored),
           initial.midX - shifted.midX > 1000, abs(initial.midX - restored.midX) < 5 {
            lines.append("Push and restore: PASS")
        } else { lines.append("Push and restore: INCONCLUSIVE") }
        return Report(beforeCount: before.count, duringCount: during.count,
                      duringOffscreen: during.filter(\.isOffscreen).count,
                      afterCount: MenuBarScanner.scan().count, lines: lines)
    }
}
