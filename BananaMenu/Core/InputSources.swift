import AppKit
import Carbon

/// One keyboard input source or input mode (e.g. "Hiragana", "ABC").
struct InputSourceInfo: Identifiable, Hashable {
    /// The input mode ID when there is one (Japanese IMEs), else the input source ID.
    let id: String
    let name: String
    let languages: [String]
}

enum InputSources {
    /// The input source the user is typing with now.
    static func current() -> InputSourceInfo? {
        guard let source = TISCopyCurrentKeyboardInputSource()?.takeRetainedValue() else { return nil }
        return info(source)
    }

    /// Every input source the user can switch to, in the order macOS lists them.
    static func selectable() -> [InputSourceInfo] {
        let filter = [
            kTISPropertyInputSourceIsSelectCapable as String: true,
            kTISPropertyInputSourceCategory as String: kTISCategoryKeyboardInputSource as String,
        ] as CFDictionary
        guard let list = TISCreateInputSourceList(filter, false)?.takeRetainedValue() as? [TISInputSource]
        else { return [] }
        var seen = Set<String>()
        return list.compactMap(info).filter { seen.insert($0.id).inserted }
    }

    static func info(_ source: TISInputSource) -> InputSourceInfo? {
        let modeID = property(source, kTISPropertyInputModeID) as? String
        guard let id = modeID ?? property(source, kTISPropertyInputSourceID) as? String else { return nil }
        let name = property(source, kTISPropertyLocalizedName) as? String ?? id
        let languages = property(source, kTISPropertyInputSourceLanguages) as? [String] ?? []
        return InputSourceInfo(id: id, name: name, languages: languages)
    }

    private static func property(_ source: TISInputSource, _ key: CFString) -> AnyObject? {
        guard let pointer = TISGetInputSourceProperty(source, key) else { return nil }
        return Unmanaged<AnyObject>.fromOpaque(pointer).takeUnretainedValue()
    }
}

/// Calls `onChange` on the main thread whenever the input source or input mode changes.
final class InputSourceMonitor {
    var onChange: ((InputSourceInfo?) -> Void)?
    var onListChange: (() -> Void)?

    init() {
        let center = DistributedNotificationCenter.default()
        center.addObserver(self, selector: #selector(selectionChanged),
                           name: Notification.Name(kTISNotifySelectedKeyboardInputSourceChanged as String),
                           object: nil, suspensionBehavior: .deliverImmediately)
        center.addObserver(self, selector: #selector(listChanged),
                           name: Notification.Name(kTISNotifyEnabledKeyboardInputSourcesChanged as String),
                           object: nil, suspensionBehavior: .deliverImmediately)
    }

    deinit { DistributedNotificationCenter.default().removeObserver(self) }

    @objc private func selectionChanged() {
        DispatchQueue.main.async { self.onChange?(InputSources.current()) }
    }

    @objc private func listChanged() {
        DispatchQueue.main.async { self.onListChange?() }
    }
}
