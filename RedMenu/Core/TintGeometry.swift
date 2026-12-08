import CoreGraphics

/// What to show on a display whose menu bar is hidden (fullscreen app, or "Automatically hide
/// and show the menu bar").
enum HiddenBarMode: String, CaseIterable, Identifiable {
    case thinLine
    case fullStrip
    case hidden

    var id: String { rawValue }

    var title: String {
        switch self {
        case .thinLine: return "Thin line"
        case .fullStrip: return "Full strip"
        case .hidden: return "Nothing"
        }
    }
}

/// Where the tint sits relative to the menu bar.
enum TintPlacement: String, CaseIterable, Identifiable {
    /// Over the whole menu bar, menu titles included. Works everywhere.
    case over
    /// Just below the menu bar's own layer, so the tint shows only through its transparent
    /// background and the menu titles stay untinted. Needs a transparent menu bar (recent macOS,
    /// "Reduce transparency" off).
    case behind

    var id: String { rawValue }

    var title: String {
        switch self {
        case .over: return "Over the menu bar"
        case .behind: return "Behind menu items (experimental)"
        }
    }
}

enum TintGeometry {
    static let thinLineHeight: CGFloat = 4

    /// Where the tint goes on one display, in AppKit screen coordinates (origin bottom left),
    /// or nil for no tint.
    /// - Parameters:
    ///   - screenFrame: `NSScreen.frame`.
    ///   - visibleFrame: `NSScreen.visibleFrame`; the gap above it is the menu bar when one is shown.
    ///   - safeAreaTop: `NSScreen.safeAreaInsets.top` (the notch height on notch MacBooks, else 0).
    ///   - barThickness: `NSStatusBar.system.thickness`.
    ///   - fullscreenActive: a fullscreen window covers this display.
    static func stripFrame(screenFrame: CGRect,
                           visibleFrame: CGRect,
                           safeAreaTop: CGFloat,
                           barThickness: CGFloat,
                           fullscreenActive: Bool,
                           mode: HiddenBarMode) -> CGRect? {
        let menuBar = screenFrame.maxY - visibleFrame.maxY
        let height: CGFloat
        if menuBar > 0.5 && !fullscreenActive {
            height = menuBar
        } else {
            switch mode {
            case .hidden: return nil
            case .thinLine: height = thinLineHeight
            case .fullStrip: height = max(barThickness, safeAreaTop, 24)
            }
        }
        return CGRect(x: screenFrame.minX, y: screenFrame.maxY - height,
                      width: screenFrame.width, height: height)
    }

    /// Where the bar that appears briefly after an input source change goes: right below the menu
    /// bar, as tall as the menu bar. When the menu bar is hidden it goes at the top of the display.
    static func flashFrame(screenFrame: CGRect, visibleFrame: CGRect, barThickness: CGFloat,
                           fullscreenActive: Bool) -> CGRect {
        let menuBar = screenFrame.maxY - visibleFrame.maxY
        let shown = menuBar > 0.5 && !fullscreenActive
        let height = shown ? menuBar : max(barThickness, 24)
        let top = shown ? screenFrame.maxY - menuBar : screenFrame.maxY
        return CGRect(x: screenFrame.minX, y: top - height, width: screenFrame.width, height: height)
    }

    /// True when one of the windows covers the whole display (a fullscreen app).
    /// Both use Quartz coordinates (origin top left of the main display).
    static func isFullscreen(windowBounds: [CGRect], displayBounds: CGRect) -> Bool {
        windowBounds.contains { w in
            abs(w.minX - displayBounds.minX) <= 1 && abs(w.minY - displayBounds.minY) <= 1 &&
            abs(w.width - displayBounds.width) <= 1 && abs(w.height - displayBounds.height) <= 1
        }
    }
}
