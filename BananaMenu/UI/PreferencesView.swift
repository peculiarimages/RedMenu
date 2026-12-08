import AppKit
import SwiftUI

struct PreferencesView: View {
    @ObservedObject var settings: Settings
    @State private var sources: [InputSourceInfo] = InputSources.selectable()
    var launchAtLogin: Binding<Bool>

    var body: some View {
        Form {
            Section {
                Toggle("Tint the menu bar", isOn: $settings.enabled)
                Toggle("Display a colored bar below the menu bar for 3 seconds after an input source change",
                       isOn: $settings.flashOnChange)
                Toggle("Launch at login", isOn: launchAtLogin)
                HStack {
                    Text("Strength")
                    Slider(value: $settings.opacity, in: 0.1...0.9)
                    Text("\(Int((settings.opacity * 100).rounded())) %")
                        .monospacedDigit()
                        .frame(width: 44, alignment: .trailing)
                }
                Picker("Tint", selection: $settings.placement) {
                    ForEach(TintPlacement.allCases) { Text($0.title).tag($0) }
                }
                Picker("When the menu bar is hidden", selection: $settings.hiddenBarMode) {
                    ForEach(HiddenBarMode.allCases) { Text($0.title).tag($0) }
                }
            }
            Section("Colors") {
                ForEach(sources) { source in
                    SourceRow(source: source, settings: settings)
                }
            }
        }
        .formStyle(.grouped)
        .frame(width: 480)
        .frame(minHeight: 360)
        .onReceive(NotificationCenter.default.publisher(for: .inputSourceListChanged)) { _ in
            sources = InputSources.selectable()
        }
    }
}

private struct SourceRow: View {
    let source: InputSourceInfo
    @ObservedObject var settings: Settings

    var body: some View {
        HStack {
            Text(source.name)
            Spacer()
            Toggle("Tint", isOn: tinted).labelsHidden()
            ColorPicker("Color", selection: color, supportsOpacity: false)
                .labelsHidden()
                .disabled(settings.hex(for: source) == nil)
        }
    }

    private var tinted: Binding<Bool> {
        Binding(
            get: { settings.hex(for: source) != nil },
            set: { on in
                if on {
                    let fallback = DefaultColors.color(forSourceID: source.id, languages: source.languages)
                    settings.setHex(fallback ?? DefaultColors.red, for: source)
                } else {
                    settings.setHex(nil, for: source)
                }
            })
    }

    private var color: Binding<Color> {
        Binding(
            get: { Color(nsColor: NSColor(hex: settings.hex(for: source) ?? "#808080") ?? .gray) },
            set: { newValue in
                if let rgb = NSColor(newValue).usingColorSpace(.sRGB) {
                    settings.setHex(Hex.format(r: rgb.redComponent, g: rgb.greenComponent, b: rgb.blueComponent),
                                    for: source)
                }
            })
    }
}

extension Notification.Name {
    static let inputSourceListChanged = Notification.Name("BananaMenuInputSourceListChanged")
}

extension NSColor {
    convenience init?(hex: String) {
        guard let c = Hex.parse(hex) else { return nil }
        self.init(srgbRed: c.r, green: c.g, blue: c.b, alpha: 1)
    }
}
