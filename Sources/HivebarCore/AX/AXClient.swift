// AXClient — thin wrapper over the Accessibility (AX) C API.
// Nonisolated; safe to call from any thread. UI layer stays in HivebarApp.

import AppKit
import ApplicationServices

public enum AXClient {

    public static var isTrusted: Bool {
        AXIsProcessTrusted()
    }

    /// Prompt the user to grant Accessibility access (shows the system alert).
    @discardableResult
    public static func promptForTrust() -> Bool {
        let key = kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String
        let opts = [key: true] as CFDictionary
        return AXIsProcessTrustedWithOptions(opts)
    }

    public static func attribute(_ element: AXUIElement, _ name: String) -> AnyObject? {
        var value: AnyObject?
        let err = AXUIElementCopyAttributeValue(element, name as CFString, &value)
        guard err == .success else { return nil }
        return value
    }

    public static func setAttribute(_ element: AXUIElement, _ name: String, _ value: AnyObject) -> Bool {
        AXUIElementSetAttributeValue(element, name as CFString, value) == .success
    }

    public static func attributeNames(_ element: AXUIElement) -> [String] {
        var names: CFArray?
        guard AXUIElementCopyAttributeNames(element, &names) == .success, let names else { return [] }
        return (names as? [String]) ?? []
    }

    public static func children(_ element: AXUIElement) -> [AXUIElement] {
        guard let arr = attribute(element, kAXChildrenAttribute) as? [AXUIElement] else { return [] }
        return arr
    }

    public static func string(_ element: AXUIElement, _ name: String) -> String? {
        attribute(element, name) as? String
    }

    public static func point(_ element: AXUIElement, _ name: String) -> CGPoint? {
        guard let val = attribute(element, name), CFGetTypeID(val) == AXValueGetTypeID() else { return nil }
        // swiftlint:disable:next force_cast
        var pt = CGPoint.zero
        guard AXValueGetValue(val as! AXValue, .cgPoint, &pt), pt.x.isFinite, pt.y.isFinite else { return nil }
        return pt
    }

    public static func size(_ element: AXUIElement, _ name: String) -> CGSize? {
        guard let val = attribute(element, name), CFGetTypeID(val) == AXValueGetTypeID() else { return nil }
        // swiftlint:disable:next force_cast
        var sz = CGSize.zero
        guard AXValueGetValue(val as! AXValue, .cgSize, &sz), sz.width.isFinite, sz.height.isFinite else { return nil }
        return sz
    }

    /// Send an AX press action to an element (used to trigger status items).
    @discardableResult
    public static func press(_ element: AXUIElement) -> Bool {
        AXUIElementPerformAction(element, kAXPressAction as CFString) == .success
    }

    /// Try to move a menu bar item to a new position via AX; returns success.
    @discardableResult
    public static func setPosition(_ element: AXUIElement, _ point: CGPoint) -> Bool {
        var pt = point
        guard let val = AXValueCreate(.cgPoint, &pt) else { return false }
        return setAttribute(element, kAXPositionAttribute, val)
    }

    /// Try to resize a menu bar item (used for spacing compression).
    @discardableResult
    public static func setSize(_ element: AXUIElement, _ size: CGSize) -> Bool {
        var sz = size
        guard let val = AXValueCreate(.cgSize, &sz) else { return false }
        return setAttribute(element, kAXSizeAttribute, val)
    }
}
