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

/// The colors RedMenu starts with before the user picks their own.
enum DefaultColors {
    static let red = "#E5332A"   // Japanese Hiragana
    static let blue = "#2F6FEB"  // English

    /// Input mode IDs of Japanese IMEs that type Hiragana.
    static let hiraganaModes: Set<String> = [
        "com.apple.inputmethod.Japanese",          // Apple Japanese IM, Hiragana
        "com.google.inputmethod.Japanese.base",    // Google Japanese Input, Hiragana
        "jp.sourceforge.inputmethod.aquaskk.Hiragana",
        "net.mtgto.inputmethod.macSKK.hiragana",
    ]

    /// Default color for an input source, or nil for no tint.
    /// - Parameters:
    ///   - id: the input mode ID when the source has one, otherwise its input source ID.
    ///   - languages: the source's languages, most important first.
    static func color(forSourceID id: String, languages: [String]) -> String? {
        if hiraganaModes.contains(id) || id.localizedCaseInsensitiveContains("hiragana") {
            return red
        }
        // Roman (英数) modes of Japanese IMEs type English.
        if id == "com.apple.inputmethod.Roman" || id.hasSuffix(".Japanese.Roman") || id.hasSuffix(".Roman") {
            return blue
        }
        if id.hasPrefix("com.apple.keylayout."), languages.first?.hasPrefix("en") == true {
            return blue
        }
        if ["com.apple.keylayout.ABC", "com.apple.keylayout.US"].contains(id) {
            return blue
        }
        return nil
    }
}
