import AppKit
import Combine
import ServiceManagement
import SwiftUI

final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private let settings = Settings.shared
    private let monitor = InputSourceMonitor()
    private var tint: TintController!
    private var statusItem: NSStatusItem!
    private var preferences: NSWindow?
    private var current: InputSourceInfo?
    private var cancellables = Set<AnyCancellable>()

    func applicationDidFinishLaunching(_ notification: Notification) {
        tint = TintController()

        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        let menu = NSMenu()
        menu.delegate = self
        statusItem.menu = menu

        monitor.onChange = { [weak self] source in
            self?.current = source
            self?.apply()
        }
        monitor.onListChange = {
            NotificationCenter.default.post(name: .inputSourceListChanged, object: nil)
        }
        settings.objectWillChange
            .receive(on: DispatchQueue.main)   // after the new value is stored
            .sink { [weak self] in self?.apply() }
            .store(in: &cancellables)

        current = InputSources.current()
        apply()
    }

    /// Puts the current source's color on the menu bar and in the status item.
    private func apply() {
        let hex = current.flatMap { settings.hex(for: $0) }
        let color = hex.flatMap { NSColor(hex: $0) }
        if settings.enabled, let color {
            tint.show(color.withAlphaComponent(settings.opacity), mode: settings.hiddenBarMode)
        } else {
            tint.show(nil, mode: settings.hiddenBarMode)
        }
        statusItem.button?.image = Self.dot(color: settings.enabled ? color : nil)
        statusItem.button?.toolTip = "RedMenu: \(current?.name ?? "unknown input source")"
    }

    /// A small round swatch of the current color, or an empty ring when nothing is tinted.
    private static func dot(color: NSColor?) -> NSImage {
        let image = NSImage(size: NSSize(width: 16, height: 16), flipped: false) { rect in
            let circle = NSBezierPath(ovalIn: rect.insetBy(dx: 2.5, dy: 2.5))
            if let color {
                color.setFill()
                circle.fill()
                NSColor.labelColor.withAlphaComponent(0.35).setStroke()
            } else {
                NSColor.labelColor.setStroke()
            }
            circle.lineWidth = 1.2
            circle.stroke()
            return true
        }
        image.isTemplate = (color == nil)
        return image
    }

    // MARK: Menu

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()
        let info = NSMenuItem(title: current?.name ?? "Unknown input source", action: nil, keyEquivalent: "")
        info.isEnabled = false
        menu.addItem(info)
        menu.addItem(.separator())

        let enabled = NSMenuItem(title: "Tint the Menu Bar", action: #selector(toggleEnabled), keyEquivalent: "")
        enabled.target = self
        enabled.state = settings.enabled ? .on : .off
        menu.addItem(enabled)

        let login = NSMenuItem(title: "Launch at Login", action: #selector(toggleLogin), keyEquivalent: "")
        login.target = self
        login.state = launchAtLogin ? .on : .off
        menu.addItem(login)

        let prefs = NSMenuItem(title: "Settings…", action: #selector(openPreferences), keyEquivalent: ",")
        prefs.target = self
        menu.addItem(prefs)

        menu.addItem(.separator())
        let about = NSMenuItem(title: "About RedMenu", action: #selector(about), keyEquivalent: "")
        about.target = self
        menu.addItem(about)
        menu.addItem(NSMenuItem(title: "Quit RedMenu", action: #selector(NSApplication.terminate(_:)),
                                keyEquivalent: "q"))
    }

    @objc private func toggleEnabled() { settings.enabled.toggle() }

    @objc private func toggleLogin() { launchAtLogin.toggle() }

    @objc private func about() {
        NSApp.activate(ignoringOtherApps: true)
        NSApp.orderFrontStandardAboutPanel(nil)
    }

    @objc private func openPreferences() {
        if preferences == nil {
            let view = PreferencesView(settings: settings, launchAtLogin: Binding(
                get: { [weak self] in self?.launchAtLogin ?? false },
                set: { [weak self] in self?.launchAtLogin = $0 }))
            let window = NSWindow(contentViewController: NSHostingController(rootView: view))
            window.title = "RedMenu Settings"
            window.styleMask = [.titled, .closable, .resizable]
            window.isReleasedWhenClosed = false
            window.center()
            preferences = window
        }
        NSApp.activate(ignoringOtherApps: true)
        preferences?.makeKeyAndOrderFront(nil)
    }

    // MARK: Launch at login

    private var launchAtLogin: Bool {
        get { SMAppService.mainApp.status == .enabled }
        set {
            do {
                if newValue { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
            } catch {
                NSLog("RedMenu: launch at login: \(error)")
            }
        }
    }
}
