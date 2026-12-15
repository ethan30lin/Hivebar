import AppKit
import Carbon

/// TextInputMenuAgent hosts the menu; the selected input source supplies its artwork.
public struct InputSourcePresentation {
    public let id: String
    public let name: String
    public let icon: NSImage?
    public let badge: String?

    public static let changed = Notification.Name(kTISNotifySelectedKeyboardInputSourceChanged as String)

    public static func current() -> Self {
        guard let source = TISCopyCurrentKeyboardInputSource()?.takeRetainedValue() else {
            return Self(id: "", localizedName: nil, iconURL: nil)
        }
        func property(_ key: CFString) -> AnyObject? {
            guard let value = TISGetInputSourceProperty(source, key) else { return nil }
            return Unmanaged<AnyObject>.fromOpaque(value).takeUnretainedValue()
        }
        return Self(id: property(kTISPropertyInputSourceID) as? String ?? "",
                    localizedName: property(kTISPropertyLocalizedName) as? String,
                    iconURL: property(kTISPropertyIconImageURL) as? URL)
    }

    init(id: String, localizedName: String?, iconURL: URL?) {
        self.id = id
        let isRime = id == "im.rime.inputmethod.Squirrel" || id.hasPrefix("im.rime.inputmethod.Squirrel.")
        // The host can report an English TIS name even with a Chinese menu.
        let label = localizedName ?? ""
        name = isRime ? L10n.text("Squirrel", "鼠须管") : (label.isEmpty ? L10n.text("Input Source", "输入法") : label)
        if let url = iconURL?.absoluteURL, url.isFileURL {
            icon = NSImage(contentsOf: url)
        } else { icon = nil }
        // Built-in keyboard layouts such as ABC have no icon file.
        badge = id == "com.apple.keylayout.ABC" ? "A" : nil
    }
}
