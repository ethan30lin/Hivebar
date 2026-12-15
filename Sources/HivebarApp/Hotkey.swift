import AppKit
import Carbon.HIToolbox
import HivebarCore

final class Hotkey {
    typealias Shortcut = AppConfig.Shortcut
    static let standard = Shortcut(key: UInt32(kVK_ANSI_H), modifiers: UInt32(controlKey | optionKey), label: "⌃⌥H")
    private var handler: EventHandlerRef?
    private var registration: EventHotKeyRef?
    private var monitor: Any?
    var action: (() -> Void)?

    init() {
        var spec = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        InstallEventHandler(GetApplicationEventTarget(), { _, event, context in
            guard let context, let event else { return OSStatus(eventNotHandledErr) }
            var id = EventHotKeyID()
            guard GetEventParameter(event, EventParamName(kEventParamDirectObject), EventParamType(typeEventHotKeyID), nil,
                                    MemoryLayout<EventHotKeyID>.size, nil, &id) == noErr,
                  id.signature == 0x48495645 else { return OSStatus(eventNotHandledErr) }
            Unmanaged<Hotkey>.fromOpaque(context).takeUnretainedValue().action?()
            return noErr
        }, 1, &spec, Unmanaged.passUnretained(self).toOpaque(), &handler)
    }

    func register(_ shortcut: Shortcut?) -> Bool {
        if let registration { UnregisterEventHotKey(registration); self.registration = nil }
        guard let shortcut else { return true }
        let id = EventHotKeyID(signature: 0x48495645, id: 1)
        return handler != nil && RegisterEventHotKey(shortcut.key, shortcut.modifiers, id,
            GetApplicationEventTarget(), 0, &registration) == noErr
    }

    func record(_ completion: @escaping (Shortcut?) -> Void) {
        stopRecording()
        monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            if event.keyCode == kVK_Escape { self?.stopRecording(); completion(nil); return nil }
            let flags = event.modifierFlags
            guard !flags.intersection([.control, .option, .command]).isEmpty,
                  let text = event.charactersIgnoringModifiers?.uppercased(), text.count == 1,
                  let first = text.unicodeScalars.first, CharacterSet.alphanumerics.contains(first) else {
                NSSound.beep(); return nil
            }
            var modifiers: UInt32 = 0, label = ""
            let keys: [(NSEvent.ModifierFlags, Int, String)] = [(.control, controlKey, "⌃"), (.option, optionKey, "⌥"), (.shift, shiftKey, "⇧"), (.command, cmdKey, "⌘")]
            for (flag, mask, glyph) in keys where flags.contains(flag) {
                modifiers |= UInt32(mask); label += glyph
            }
            self?.stopRecording()
            completion(Shortcut(key: UInt32(event.keyCode), modifiers: modifiers, label: label + text))
            return nil
        }
    }

    func stopRecording() { if let monitor { NSEvent.removeMonitor(monitor); self.monitor = nil } }
    deinit {
        stopRecording()
        if let registration { UnregisterEventHotKey(registration) }
        if let handler { RemoveEventHandler(handler) }
    }
}
