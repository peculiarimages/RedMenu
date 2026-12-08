import XCTest
@testable import BananaMenu

final class HexTests: XCTestCase {
    func testParse() {
        let c = Hex.parse("#FF8000")
        XCTAssertEqual(c?.r, 1)
        XCTAssertEqual(c?.g ?? 0, 128.0 / 255, accuracy: 0.0001)
        XCTAssertEqual(c?.b, 0)
        XCTAssertNotNil(Hex.parse("2f6feb"))
        XCTAssertNil(Hex.parse("#12345"))
        XCTAssertNil(Hex.parse("#GGGGGG"))
    }

    func testRoundTrip() {
        for hex in [DefaultColors.red, DefaultColors.blue, "#000000", "#FFFFFF"] {
            let c = Hex.parse(hex)!
            XCTAssertEqual(Hex.format(r: c.r, g: c.g, b: c.b), hex)
        }
    }
}

final class DefaultColorTests: XCTestCase {
    func testHiraganaIsRed() {
        XCTAssertEqual(DefaultColors.color(forSourceID: "com.apple.inputmethod.Japanese", languages: ["ja"]),
                       DefaultColors.red)
        XCTAssertEqual(DefaultColors.color(forSourceID: "com.google.inputmethod.Japanese.base", languages: ["ja"]),
                       DefaultColors.red)
    }

    func testEnglishIsBlue() {
        XCTAssertEqual(DefaultColors.color(forSourceID: "com.apple.keylayout.ABC", languages: ["en"]),
                       DefaultColors.blue)
        XCTAssertEqual(DefaultColors.color(forSourceID: "com.apple.keylayout.US", languages: []),
                       DefaultColors.blue)
        XCTAssertEqual(DefaultColors.color(forSourceID: "com.apple.inputmethod.Roman", languages: ["en"]),
                       DefaultColors.blue)
        XCTAssertEqual(DefaultColors.color(forSourceID: "com.google.inputmethod.Japanese.Roman", languages: ["en"]),
                       DefaultColors.blue)
    }

    func testJapaneseModes() {
        XCTAssertEqual(DefaultColors.color(forSourceID: "com.apple.inputmethod.Japanese.Katakana", languages: ["ja"]),
                       DefaultColors.orange)
        XCTAssertEqual(DefaultColors.color(forSourceID: "com.apple.inputmethod.Japanese.FullWidthRoman",
                                           languages: ["ja"]), DefaultColors.lightBlue)
    }

    func testCommonLanguages() {
        XCTAssertEqual(DefaultColors.color(forSourceID: "com.apple.keylayout.German", languages: ["de"]), "#6D7B8D")
        XCTAssertEqual(DefaultColors.color(forSourceID: "com.apple.keylayout.British", languages: ["en-GB"]),
                       DefaultColors.blue)
        XCTAssertEqual(DefaultColors.color(forSourceID: "com.apple.inputmethod.Korean.2SetKorean",
                                           languages: ["ko"]), "#8E44AD")
        XCTAssertEqual(DefaultColors.color(forLanguage: "zh-Hans"), "#E0A800")
        XCTAssertEqual(DefaultColors.color(forLanguage: "zh-Hant-TW"), "#A0522D")
        XCTAssertEqual(DefaultColors.color(forLanguage: "zh-TW"), "#A0522D")
        XCTAssertEqual(DefaultColors.color(forLanguage: "zh-CN"), "#E0A800")
    }

    func testDistinctFromJapaneseAndEnglish() {
        let reserved: Set<String> = [DefaultColors.red, DefaultColors.blue, DefaultColors.orange]
        for (language, hex) in DefaultColors.byLanguage where !["en", "ja"].contains(language) {
            XCTAssertFalse(reserved.contains(hex), language)
            XCTAssertNotNil(Hex.parse(hex), language)
        }
    }

    func testUnknownHasNoTint() {
        XCTAssertNil(DefaultColors.color(forSourceID: "com.example.keylayout.Klingon", languages: ["tlh"]))
    }
}

final class SettingsTests: XCTestCase {
    private var defaults: UserDefaults!

    override func setUp() {
        defaults = UserDefaults(suiteName: "BananaMenuTests-\(UUID().uuidString)")
    }

    func testDefaultsAndOverrides() {
        let settings = Settings(defaults: defaults)
        let abc = InputSourceInfo(id: "com.apple.keylayout.ABC", name: "ABC", languages: ["en"])
        XCTAssertTrue(settings.enabled)
        XCTAssertEqual(settings.opacity, Settings.defaultOpacity)
        XCTAssertEqual(settings.hiddenBarMode, .thinLine)
        XCTAssertEqual(settings.placement, .over)
        XCTAssertTrue(settings.flashOnChange)
        XCTAssertEqual(settings.hex(for: abc), DefaultColors.blue)

        settings.setHex("#00FF00", for: abc)
        XCTAssertEqual(settings.hex(for: abc), "#00FF00")
        settings.setHex(nil, for: abc)
        XCTAssertNil(settings.hex(for: abc))
        settings.hiddenBarMode = .hidden
        settings.placement = .behind

        let reloaded = Settings(defaults: defaults)
        XCTAssertNil(reloaded.hex(for: abc))
        XCTAssertEqual(reloaded.hiddenBarMode, .hidden)
        XCTAssertEqual(reloaded.placement, .behind)
        reloaded.resetColor(for: abc)
        XCTAssertEqual(reloaded.hex(for: abc), DefaultColors.blue)
    }
}

final class GeometryTests: XCTestCase {
    let screen = CGRect(x: 0, y: 0, width: 1512, height: 982)

    func testShownMenuBarIsCoveredExactly() {
        let visible = CGRect(x: 0, y: 0, width: 1512, height: 982 - 37)
        let frame = TintGeometry.stripFrame(screenFrame: screen, visibleFrame: visible, safeAreaTop: 37,
                                            barThickness: 24, fullscreenActive: false, mode: .hidden)
        XCTAssertEqual(frame, CGRect(x: 0, y: 982 - 37, width: 1512, height: 37))
    }

    func testHiddenMenuBarModes() {
        let line = TintGeometry.stripFrame(screenFrame: screen, visibleFrame: screen, safeAreaTop: 0,
                                           barThickness: 24, fullscreenActive: false, mode: .thinLine)
        XCTAssertEqual(line?.height, TintGeometry.thinLineHeight)
        XCTAssertEqual(line?.maxY, screen.maxY)

        let strip = TintGeometry.stripFrame(screenFrame: screen, visibleFrame: screen, safeAreaTop: 37,
                                            barThickness: 24, fullscreenActive: false, mode: .fullStrip)
        XCTAssertEqual(strip?.height, 37)

        XCTAssertNil(TintGeometry.stripFrame(screenFrame: screen, visibleFrame: screen, safeAreaTop: 0,
                                             barThickness: 24, fullscreenActive: false, mode: .hidden))
    }

    func testFullscreenUsesHiddenMode() {
        let visible = CGRect(x: 0, y: 0, width: 1512, height: 982 - 24)
        let frame = TintGeometry.stripFrame(screenFrame: screen, visibleFrame: visible, safeAreaTop: 0,
                                            barThickness: 24, fullscreenActive: true, mode: .thinLine)
        XCTAssertEqual(frame?.height, TintGeometry.thinLineHeight)
    }

    func testSecondDisplayOffset() {
        let second = CGRect(x: 1512, y: -200, width: 3840, height: 2160)
        let visible = CGRect(x: 1512, y: -200, width: 3840, height: 2160 - 24)
        let frame = TintGeometry.stripFrame(screenFrame: second, visibleFrame: visible, safeAreaTop: 0,
                                            barThickness: 24, fullscreenActive: false, mode: .thinLine)
        XCTAssertEqual(frame, CGRect(x: 1512, y: 2160 - 200 - 24, width: 3840, height: 24))
    }

    func testFlashBarSitsRightBelowTheMenuBar() {
        let visible = CGRect(x: 0, y: 0, width: 1512, height: 982 - 37)
        let frame = TintGeometry.flashFrame(screenFrame: screen, visibleFrame: visible, barThickness: 24,
                                            fullscreenActive: false)
        XCTAssertEqual(frame, CGRect(x: 0, y: 982 - 74, width: 1512, height: 37))
    }

    func testFlashBarAtTopWhenMenuBarHidden() {
        let frame = TintGeometry.flashFrame(screenFrame: screen, visibleFrame: screen, barThickness: 24,
                                            fullscreenActive: false)
        XCTAssertEqual(frame, CGRect(x: 0, y: 982 - 24, width: 1512, height: 24))
    }

    func testFullscreenDetection() {
        let display = CGRect(x: 0, y: 0, width: 1512, height: 982)
        XCTAssertTrue(TintGeometry.isFullscreen(windowBounds: [CGRect(x: 0, y: 0, width: 1512, height: 982)],
                                                displayBounds: display))
        XCTAssertFalse(TintGeometry.isFullscreen(windowBounds: [CGRect(x: 0, y: 24, width: 1512, height: 958)],
                                                 displayBounds: display))
        XCTAssertFalse(TintGeometry.isFullscreen(windowBounds: [], displayBounds: display))
    }
}
