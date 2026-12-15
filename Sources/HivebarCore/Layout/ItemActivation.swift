import AppKit
import ApplicationServices

public enum ItemActivation {
    /// Called after the divider has settled. A stale AX position can now point at
    /// an entirely different app. Only click a verified, unobstructed status item.
    public static func click(_ item: MenuBarItemModel, row: CGRect, singleItem: Bool) -> Bool {
        guard AXClient.isTrusted, CGPreflightPostEventAccess(), NSEvent.pressedMouseButtons == 0,
              let main = NSScreen.screens.first,
              let screen = NSScreen.screens.first(where: { $0.frame.contains(CGPoint(x: row.midX, y: row.midY)) }),
              let original = CGEvent(source: nil),
              original.flags.intersection([.maskCommand, .maskControl, .maskShift, .maskAlternate]).isEmpty else { return false }
        let top = main.frame.maxY - row.maxY
        let visible = StatusWindow.snapshot().filter {
            $0.visible && $0.pid == item.pid && abs($0.frame.minY - top) < 1 && abs($0.frame.height - row.height) < 1
        }
        let target: StatusWindow?
        if singleItem && visible.count == 1 {
            target = visible.first
        } else {
            guard let origin = AXClient.point(item.element, kAXPositionAttribute),
                  let size = AXClient.size(item.element, kAXSizeAttribute) else { return false }
            let ax = CGRect(origin: origin, size: size)
            target = visible.first { abs($0.frame.midX - ax.midX) < 6 && abs($0.frame.midY - ax.midY) < 6 }
        }
        guard let target else { return false }
        let point = CGPoint(x: target.frame.midX, y: target.frame.midY)
        let right = screen.auxiliaryTopRightArea ?? screen.frame
        guard point.x > right.minX, point.x < right.maxX,
              StatusWindow.isFrontmost(target, at: point),
              let down = CGEvent(mouseEventSource: nil, mouseType: .leftMouseDown, mouseCursorPosition: point, mouseButton: .left),
              let up = CGEvent(mouseEventSource: nil, mouseType: .leftMouseUp, mouseCursorPosition: point, mouseButton: .left) else { return false }
        for event in [down, up] {
            event.flags = []
            event.setIntegerValueField(.mouseEventClickState, value: 1)
            event.post(tap: .cghidEventTap)
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.09) {
            guard let current = CGEvent(source: nil)?.location,
                  hypot(current.x - point.x, current.y - point.y) < 2 else { return }
            CGWarpMouseCursorPosition(original.location)
        }
        return true
    }

    /// Offscreen items cannot safely receive a coordinate click. A timeout can
    /// mean the menu is already tracking; do not duplicate the same action.
    public static func accessibilityAction(_ item: MenuBarItemModel) -> Bool {
        let result = AXUIElementPerformAction(item.element, kAXPressAction as CFString)
        if result == .success || result == .cannotComplete { return true }
        return AXUIElementPerformAction(item.element, kAXShowMenuAction as CFString) == .success
    }
}
