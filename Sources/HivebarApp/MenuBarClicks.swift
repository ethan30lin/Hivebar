import AppKit
import HivebarCore

/// The menu bar can consume a mouse-up before AppKit's global monitor sees it.
/// Listen only to left-button releases, never intercept or modify them.
final class MenuBarClicks {
    private weak var model: BarModel?
    private var tap: CFMachPort?
    private var source: CFRunLoopSource?
    private var firstClick: (time: TimeInterval, point: CGPoint)?

    init(model: BarModel) { self.model = model }

    func install() {
        guard tap == nil, AXClient.isTrusted else { return }
        let mask = CGEventMask(1) << CGEventType.leftMouseUp.rawValue
        let callback: CGEventTapCallBack = { _, type, event, context in
            guard let context else { return Unmanaged.passUnretained(event) }
            let owner = Unmanaged<MenuBarClicks>.fromOpaque(context).takeUnretainedValue()
            if type == .leftMouseUp {
                owner.handle(event)
            } else if let tap = owner.tap, type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
                CGEvent.tapEnable(tap: tap, enable: true)
            }
            return Unmanaged.passUnretained(event)
        }
        guard let port = CGEvent.tapCreate(tap: .cgSessionEventTap, place: .tailAppendEventTap,
                                         options: .listenOnly, eventsOfInterest: mask, callback: callback,
                                         userInfo: Unmanaged.passUnretained(self).toOpaque()),
              let loopSource = CFMachPortCreateRunLoopSource(nil, port, 0) else {
            Log.error("Menu bar double-click monitor unavailable")
            return
        }
        tap = port; source = loopSource
        CFRunLoopAddSource(CFRunLoopGetMain(), loopSource, .commonModes)
        CGEvent.tapEnable(tap: port, enable: true)
    }

    deinit {
        if let source { CFRunLoopRemoveSource(CFRunLoopGetMain(), source, .commonModes) }
        if let tap { CFMachPortInvalidate(tap) }
    }

    private func handle(_ event: CGEvent) {
        let first = firstClick
        firstClick = nil
        guard let model, model.state == .collapsed, !model.editing,
              event.flags.intersection([.maskControl, .maskCommand, .maskShift, .maskAlternate]).isEmpty,
              let window = model.engine.dividers.controlItem.button?.window,
              let screen = window.screen, let primary = NSScreen.screens.first else { return }
        let point = CGPoint(x: event.location.x, y: primary.frame.maxY - event.location.y)
        let left = screen.auxiliaryTopRightArea?.minX ?? screen.frame.minX
        let bar = CGRect(x: left, y: window.frame.minY, width: screen.frame.maxX - left, height: window.frame.height)
        guard MenuBarInteraction.isBlank(point, bar: bar, control: window.frame, occupied: []) else { return }
        let time = ProcessInfo.processInfo.systemUptime
        guard let first, time - first.time <= NSEvent.doubleClickInterval,
              hypot(first.point.x - point.x, first.point.y - point.y) <= 5 else {
            firstClick = (time, point); return
        }
        let control = window.frame
        let top = primary.frame.maxY
        DispatchQueue.main.async { [weak model] in
            guard let model, model.state == .collapsed, !model.editing else { return }
            // AX may still report pre-collapse positions. Inspect live status windows
            // only on double click, outside the tap, and never read their contents.
            guard let windows = CGWindowListCopyWindowInfo(.optionOnScreenOnly, kCGNullWindowID) as? [[String: Any]] else { return }
            let occupied = windows.compactMap { info -> CGRect? in
                guard let layer = info[kCGWindowLayer as String] as? Int, layer >= NSWindow.Level.statusBar.rawValue,
                      let value = info[kCGWindowBounds as String] as? NSDictionary,
                      let rect = CGRect(dictionaryRepresentation: value) else { return nil }
                return CGRect(x: rect.minX, y: top - rect.maxY, width: rect.width, height: rect.height)
            }
            guard MenuBarInteraction.isBlank(point, bar: bar, control: control, occupied: occupied) else { return }
            model.showAllHidden()
            Log.info("Double click: all hidden panel visible=\(model.panelVisible)")
        }
    }
}
