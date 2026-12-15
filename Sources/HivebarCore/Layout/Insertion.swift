import Foundation

/// A drop is relative to a stable neighbour rather than a potentially stale index.
public struct Insertion: Equatable {
    public let anchor: String
    public let after: Bool

    public init(anchor: String, after: Bool) {
        self.anchor = anchor
        self.after = after
    }

    public static func at(slot: Int, in row: [String], moving id: String) -> Self? {
        let index = min(row.count, max(0, slot))
        if let old = row.firstIndex(of: id), index == old || index == old + 1 { return nil }
        if index < row.count { return Self(anchor: row[index], after: false) }
        return row.last.map { Self(anchor: $0, after: true) }
    }

    public func verified(_ id: String, in row: [String]) -> Bool {
        guard let i = row.firstIndex(of: id), let j = row.firstIndex(of: anchor) else { return false }
        return i == j + (after ? 1 : -1)
    }

    public func destination(in frame: CGRect) -> CGFloat {
        let inset = min(3, frame.width / 4)
        return after ? frame.maxX - inset : frame.minX + inset
    }
}
