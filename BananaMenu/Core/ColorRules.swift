import Foundation

/// Hex colors ("#RRGGBB") as stored in the settings.
enum Hex {
    /// Parses "#RRGGBB" or "RRGGBB" into components from 0 to 1.
    static func parse(_ string: String) -> (r: Double, g: Double, b: Double)? {
        var s = string.trimmingCharacters(in: .whitespaces)
        if s.hasPrefix("#") { s.removeFirst() }
        guard s.count == 6, let value = UInt32(s, radix: 16) else { return nil }
        return (Double((value >> 16) & 0xFF) / 255,
                Double((value >> 8) & 0xFF) / 255,
                Double(value & 0xFF) / 255)
    }

    /// Formats components from 0 to 1 as "#RRGGBB".
    static func format(r: Double, g: Double, b: Double) -> String {
        func byte(_ v: Double) -> Int { Int((min(max(v, 0), 1) * 255).rounded()) }
        return String(format: "#%02X%02X%02X", byte(r), byte(g), byte(b))
    }
}

/// The colors BananaMenu starts with before the user picks their own. Every one can be changed in
/// Settings; these only make a sensible first impression for common languages.
enum DefaultColors {
    static let red = "#E5332A"        // Japanese Hiragana
    static let orange = "#F07F2E"     // Japanese Katakana
    static let lightBlue = "#5B8DEF"  // Japanese full-width Roman
    static let blue = "#2F6FEB"       // English

    /// Input mode IDs of Japanese IMEs that type Hiragana.
    static let hiraganaModes: Set<String> = [
        "com.apple.inputmethod.Japanese",          // Apple Japanese IM, Hiragana
        "com.google.inputmethod.Japanese.base",    // Google Japanese Input, Hiragana
        "jp.sourceforge.inputmethod.aquaskk.Hiragana",
        "net.mtgto.inputmethod.macSKK.hiragana",
    ]

    /// Default color by language (BCP 47 tag, or its base language), picked to be told apart easily.
    static let byLanguage: [String: String] = [
        "en": blue,
        "ja": red,
        "zh-Hans": "#E0A800",  // amber
        "zh-Hant": "#A0522D",  // sienna
        "zh-TW": "#A0522D",
        "zh-HK": "#A0522D",
        "zh": "#E0A800",
        "yue": "#A0522D",
        "ko": "#8E44AD",       // purple
        "es": "#F4C430",       // saffron
        "fr": "#1ABC9C",       // turquoise
        "de": "#6D7B8D",       // slate
        "it": "#27AE60",       // green
        "pt": "#16A085",       // sea green
        "nl": "#FF6F00",       // deep orange
        "ru": "#E91E63",       // pink
        "uk": "#00BCD4",       // cyan
        "pl": "#795548",       // brown
        "tr": "#D81B60",       // raspberry
        "el": "#0097A7",       // teal
        "ar": "#7CB342",       // olive green
        "fa": "#9E9D24",       // olive
        "he": "#3F51B5",       // indigo
        "hi": "#FF7043",       // coral
        "th": "#AB47BC",       // orchid
        "vi": "#FFB300",       // gold
        "id": "#26A69A",       // teal green
        "sv": "#546E7A",       // blue grey
        "no": "#546E7A",
        "nb": "#546E7A",
        "da": "#546E7A",
        "fi": "#546E7A",
    ]

    /// Default color for an input source, or nil for no tint.
    /// - Parameters:
    ///   - id: the input mode ID when the source has one, otherwise its input source ID.
    ///   - languages: the source's languages, most important first.
    static func color(forSourceID id: String, languages: [String]) -> String? {
        if hiraganaModes.contains(id) || id.localizedCaseInsensitiveContains("hiragana") {
            return red
        }
        if id.localizedCaseInsensitiveContains("katakana") || id.hasSuffix("HalfWidthKana") {
            return orange
        }
        if id.hasSuffix("FullWidthRoman") {
            return lightBlue
        }
        // Roman (英数) modes of Japanese IMEs type English.
        if id == "com.apple.inputmethod.Roman" || id.hasSuffix(".Roman") {
            return blue
        }
        if let language = languages.first, let color = color(forLanguage: language) {
            return color
        }
        if ["com.apple.keylayout.ABC", "com.apple.keylayout.US"].contains(id) {
            return blue
        }
        return nil
    }

    /// Default color for a language tag such as "en", "en-GB" or "zh-Hant", or nil.
    static func color(forLanguage tag: String) -> String? {
        if let exact = byLanguage[tag] { return exact }
        let parts = tag.split(separator: "-").map(String.init)
        if parts.count >= 2, let scripted = byLanguage["\(parts[0])-\(parts[1])"] { return scripted }
        if let base = parts.first { return byLanguage[base] }
        return nil
    }
}
