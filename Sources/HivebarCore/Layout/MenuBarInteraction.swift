import Foundation

public enum MenuBarInteraction {
    /// All coordinates are AppKit screen points. Stay on the status side of a notch.
    public static func isBlank(_ point: CGPoint, bar: CGRect, control: CGRect, occupied: [CGRect]) -> Bool {
        guard bar.contains(point), point.x < control.minX,
              point.x >= control.minX - 240 else { return false }
        return !occupied.contains { $0.insetBy(dx: -2, dy: 0).contains(point) }
    }
}

/// An expansion triggered by a shortcut may start with the pointer off the bar.
/// Only count a departure after the pointer has been on the bar or in its panel.
public struct RevealLifetime {
    private var entered: Bool
    private var leftAt: TimeInterval?
    private let deadline: TimeInterval?
    public init(start: TimeInterval, seconds: Double, inside: Bool) {
        entered = inside
        deadline = seconds > 0 ? start + seconds : nil
    }
    public mutating func shouldClose(now: TimeInterval, inside: Bool) -> Bool {
        if let deadline, now >= deadline { return true }
        if inside {
            entered = true
            leftAt = nil
            return false
        }
        guard entered else { return false }
        guard let leftAt else {
            self.leftAt = now
            return false
        }
        return now >= leftAt + 2
    }
}
