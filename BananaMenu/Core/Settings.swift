import Foundation

/// BananaMenu's preferences, kept in UserDefaults.
final class Settings: ObservableObject {
    static let shared = Settings()

    private let defaults: UserDefaults

    /// Tint on or off.
    @Published var enabled: Bool { didSet { defaults.set(enabled, forKey: Keys.enabled) } }
    /// How strong the tint is, from 0.1 to 0.9. Menu text must stay readable through it.
    @Published var opacity: Double { didSet { defaults.set(opacity, forKey: Keys.opacity) } }
    /// What to show when the menu bar is hidden.
    @Published var hiddenBarMode: HiddenBarMode {
        didSet { defaults.set(hiddenBarMode.rawValue, forKey: Keys.hiddenBarMode) }
    }
    /// Whether the tint sits over the menu bar or behind its items.
    @Published var placement: TintPlacement {
        didSet { defaults.set(placement.rawValue, forKey: Keys.placement) }
    }
    /// Also show a colored bar right below the menu bar for a few seconds after each change.
    @Published var flashOnChange: Bool { didSet { defaults.set(flashOnChange, forKey: Keys.flashOnChange) } }
    /// The user's choices: input source ID -> "#RRGGBB", or "" for no tint.
    /// Sources missing here use `DefaultColors`.
    @Published private(set) var colors: [String: String] {
        didSet { defaults.set(colors, forKey: Keys.colors) }
    }

    enum Keys {
        static let enabled = "enabled"
        static let opacity = "opacity"
        static let hiddenBarMode = "hiddenBarMode"
        static let colors = "colors"
        static let placement = "placement"
        static let flashOnChange = "flashOnChange"
    }

    static let defaultOpacity = 0.35
    /// How long the bar below the menu bar stays after a change.
    static let flashSeconds: TimeInterval = 3
    /// The bar below the menu bar covers content, so it is strong regardless of the tint strength.
    static let flashOpacity = 0.85

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        enabled = defaults.object(forKey: Keys.enabled) as? Bool ?? true
        opacity = defaults.object(forKey: Keys.opacity) as? Double ?? Settings.defaultOpacity
        hiddenBarMode = HiddenBarMode(rawValue: defaults.string(forKey: Keys.hiddenBarMode) ?? "") ?? .thinLine
        placement = TintPlacement(rawValue: defaults.string(forKey: Keys.placement) ?? "") ?? .over
        flashOnChange = defaults.object(forKey: Keys.flashOnChange) as? Bool ?? true
        colors = defaults.dictionary(forKey: Keys.colors) as? [String: String] ?? [:]
    }

    /// The tint for a source as "#RRGGBB", or nil for none.
    func hex(for source: InputSourceInfo) -> String? {
        if let chosen = colors[source.id] {
            return chosen.isEmpty ? nil : chosen
        }
        return DefaultColors.color(forSourceID: source.id, languages: source.languages)
    }

    /// Sets the tint for a source; nil means no tint.
    func setHex(_ hex: String?, for source: InputSourceInfo) {
        colors[source.id] = hex ?? ""
    }

    /// Forgets the user's choice so the source uses its default again.
    func resetColor(for source: InputSourceInfo) {
        colors[source.id] = nil
    }
}
