import AppKit
import ApplicationServices

public enum ItemMover {
    public static func destination(_ target: MenuBarSection, bounds: SectionBoundaries, control: CGRect, item: MenuBarItemModel) -> CGPoint? {
        guard let frame = item.frame, bounds.regular.width < 100, bounds.permanent.width < 100,
              control.minX >= bounds.regular.maxX else { return nil }
        let x: CGFloat
        switch target {
        case .shown: x = control.maxX + 3
        case .hidden: x = bounds.regular.minX - 3
        case .alwaysHidden: x = bounds.permanent.minX - 3
        }
        return CGPoint(x: x, y: frame.midY)
    }

    // WindowServer mirrors status items relative to the right edge, including on
    // displays with negative origins. Both ends must be reachable on the same bar.
    struct Row {
        let left, right, top: CGFloat

        func match(_ item: MenuBarItemModel, windows: [StatusWindow], screens: [NSScreen], main: NSScreen) -> StatusWindow? {
            guard let frame = item.frame else { return nil }
            let matches = windows.filter {
                $0.visible && $0.pid == item.pid && abs($0.frame.minY - top) < 1 &&
                $0.frame.midX > left && $0.frame.midX < right && abs($0.frame.width - frame.width) <= 5
            }
            // A changing clock, badge or network rate can shift the whole row
            // between AX scans. A single unambiguous window can be re-anchored.
            if matches.count == 1 && item.bundleId != "com.apple.controlcenter" && item.ordinal == 0 &&
                windows.filter({ $0.visible && $0.pid == item.pid && abs($0.frame.minY - top) < 1 }).count == 1 {
                return matches.first
            }
            let offsets = screens.filter { abs(main.frame.maxY - $0.frame.maxY - frame.minY) < 1 }
                .map { $0.frame.maxX - frame.midX }
            let exact = matches.filter { candidate in
                offsets.contains { abs(right - candidate.frame.midX - $0) <= 5 }
            }
            return exact.count == 1 ? exact.first : nil
        }
    }

    static func route(frame: CGRect, pid: pid_t, endX: CGFloat, referenceRight: CGFloat,
                      row: Row, windows: [StatusWindow]) -> (StatusWindow, CGPoint)? {
        let dx = row.right - referenceRight
        let x = endX + dx
        guard x > row.left, x < row.right else { return nil }
        let candidates = windows.filter { w in
            w.visible && w.pid == pid && abs(w.frame.minY - row.top) < 1 &&
            abs(w.frame.midX - (frame.midX + dx)) <= 5 && abs(w.frame.width - frame.width) <= 5 &&
            w.frame.midX > row.left && w.frame.midX < row.right
        }
        guard candidates.count == 1, let hit = candidates.first else { return nil }
        return (hit, CGPoint(x: x, y: hit.frame.midY))
    }

    public static func move(_ item: MenuBarItemModel, to destination: CGPoint, control: CGRect,
                            anchor: MenuBarItemModel?, insertion: Insertion?, completion: @escaping () -> Void) {
        defer { DispatchQueue.main.asyncAfter(deadline: .now() + 0.95, execute: completion) }
        let screens = NSScreen.screens
        guard AXClient.isTrusted, let frame = item.frame, let main = screens.first,
              let reference = screens.first(where: { $0.frame.contains(CGPoint(x: control.midX, y: control.midY)) }),
              frame.width < 300, frame.height > 0, NSEvent.pressedMouseButtons == 0 else { return }
        let windows = StatusWindow.snapshot()
        // Resolve both icons against a single fresh snapshot. AppKit can change
        // the active screen between a drag's start and its release.
        let rows = screens.map { screen in
            Row(left: screen.auxiliaryTopRightArea?.minX ?? screen.frame.minX,
                right: screen.frame.maxX, top: main.frame.maxY - screen.frame.maxY)
        }.sorted { $0.right - $0.left > $1.right - $1.left }
        let routes = rows.lazy.compactMap { row -> (StatusWindow, CGPoint)? in
            guard let source = row.match(item, windows: windows, screens: screens, main: main) else { return nil }
            let endX: CGFloat
            if let anchor, let insertion {
                guard let neighbour = row.match(anchor, windows: windows, screens: screens, main: main) else { return nil }
                endX = insertion.destination(in: neighbour.frame)
            } else { endX = destination.x + row.right - reference.frame.maxX }
            guard let pair = route(frame: source.frame, pid: item.pid, endX: endX,
                                   referenceRight: row.right, row: row, windows: windows),
                  StatusWindow.isFrontmost(pair.0, at: CGPoint(x: pair.0.frame.midX, y: pair.0.frame.midY)),
                  let landing = windows.first(where: { $0.visible && $0.frame.contains(pair.1) }),
                  StatusWindow.isFrontmost(landing, at: pair.1) else { return nil }
            return pair
        }
        guard let (hit, end) = routes.first else { Log.info("No accessible menu row for move"); return }
        Log.info("Moving status item: \(hit.frame.midX) to \(end.x), row=\(end.y)")
        let start = CGPoint(x: hit.frame.midX, y: hit.frame.midY)
        let source = CGEventSource(stateID: .combinedSessionState)
        let original = CGEvent(source: nil)
        guard let original, original.flags.intersection([.maskCommand, .maskControl, .maskShift, .maskAlternate]).isEmpty else { return }
        func event(_ type: CGEventType, _ location: CGPoint) -> CGEvent? {
            let event = CGEvent(mouseEventSource: source, mouseType: type, mouseCursorPosition: location, mouseButton: .left)
            event?.flags = original.flags.union(.maskCommand)
            event?.setIntegerValueField(.mouseEventClickState, value: 1)
            return event
        }
        // Let WindowServer switch the active menu bar before beginning the drag.
        // Create the mouse-up at release time, not with the mouse-down timestamp.
        CGWarpMouseCursorPosition(start)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.08) {
            guard let current = CGEvent(source: nil)?.location,
                  hypot(current.x - start.x, current.y - start.y) < 3,
                  NSEvent.pressedMouseButtons == 0, StatusWindow.isFrontmost(hit, at: start),
                  let down = event(.leftMouseDown, start), let up = event(.leftMouseUp, end) else { return }
            down.post(tap: .cghidEventTap)
            for i in 1...20 {
                let step = CGPoint(x: start.x + (end.x - start.x) * CGFloat(i) / 20, y: start.y)
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.10 + Double(i) * 0.016) {
                    event(.leftMouseDragged, step)?.post(tap: .cghidEventTap)
                }
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.52) {
                up.timestamp = DispatchTime.now().uptimeNanoseconds
                up.post(tap: .cghidEventTap)
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.60) {
                let restore = CGEvent(mouseEventSource: source, mouseType: .mouseMoved,
                                      mouseCursorPosition: original.location, mouseButton: .left)
                restore?.flags = original.flags
                restore?.post(tap: .cghidEventTap)
            }
        }
    }
}
