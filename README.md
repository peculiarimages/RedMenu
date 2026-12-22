<img src="docs/images/icon.png" width="128" alt="RedMenu icon">

# RedMenu

**See your input mode at a glance: RedMenu tints the macOS menu bar by input source.**

> It's made completely by Claude. I'm sharing it here so you can just download it instead of spending a couple of hours prompting to build it yourself. ;)

On big and multiple displays, and when you blind type text that mixes languages in a single
sentence (Japanese and English, say), it is easy to lose track of which input mode you are in. The
little input menu icon is far away and tiny. RedMenu colors the menu bar on every display to match the
current input source: red for Japanese Hiragana and blue for English, for example. You pick
the colors.

> Version 0.1.1, signed with a Developer ID and notarized by Apple. Download from [outside.center](https://www.outside.center/macos-apps/redmenu/) or [GitHub Releases](https://github.com/peculiarimages/RedMenu/releases/latest).

## What it does

- Tints the menu bar on every display when you switch input source or input mode (Hiragana,
  Katakana, Romaji, ABC, and so on).
- Optionally flashes a colored bar right below the menu bar for 2 seconds after each change, so
  it catches your eye wherever you are looking.
- Lets you pick a color for each input source, or turn the tint off for a source.
- Keeps the tint see-through so menu titles stay readable; you set how strong it is.
- Clicks go straight through the tint, and dropdown menus are not tinted.
- When the menu bar is hidden (a fullscreen app, or an auto-hiding menu bar), it shows a thin line,
  a full strip, or nothing; you choose which.
- Needs no permissions: no Accessibility, no Screen Recording.

Default colors: red for Hiragana and orange for Katakana (Apple Japanese IM, Google Japanese Input, AquaSKK, macSKK), blue for English and the Roman/英数 modes of Japanese IMEs, and distinct colors for about 30 other common languages (Chinese, Korean, Spanish, French, German, Russian, Arabic, Hebrew, Hindi, Thai and more). Every color can be changed or turned off in Settings.

## How it works

![Switching from English to Hiragana and back: the menu bar turns red, then blue, and a bar of the new color shows below it for 2 seconds](docs/images/how-it-works.gif)

RedMenu listens for macOS's input source change notification (Text Input Sources) and puts a
borderless, click-through, translucent window over each display's menu bar. macOS has no way to
recolor the real menu bar, so the tint sits on top of it.

## Building

Requires macOS 13 or later, Xcode and [XcodeGen](https://github.com/yonaskolb/XcodeGen).

```sh
xcodegen generate
xcodebuild -project RedMenu.xcodeproj -scheme RedMenu -destination 'platform=macOS' test
xcodebuild -project RedMenu.xcodeproj -scheme RedMenu -configuration Release build
```

## License

MIT. See [LICENSE](LICENSE).
