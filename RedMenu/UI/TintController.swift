import AppKit
import QuartzCore

/// A click-through, see-through colored strip that sits over one display's menu bar.
final class TintWindow: NSWindow {
    init(frame: NSRect) {
        super.init(contentRect: frame, styleMask: .borderless, backing: .buffered, defer: false)
        isOpaque = false
        backgroundColor = .clear
        hasShadow = false
        ignoresMouseEvents = true
        isReleasedWhenClosed = false
        level = TintWindow.level(for: .over)
        collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle, .fullScreenAuxiliary]
        animationBehavior = .none
        let view = NSView(frame: NSRect(origin: .zero, size: frame.size))
        view.wantsLayer = true
        view.autoresizingMask = [.width, .height]
        contentView = view
    }

    static func level(for placement: TintPlacement) -> NSWindow.Level {
        switch placement {
        case .over:
            // Above the menu bar and its status items, below dropdown menus (popUpMenu level).
            return NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.statusWindow)) + 1)
        case .behind:
            // Just under the menu bar, still above every normal window.
            return NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.mainMenuWindow)) - 1)
        }
    }

    /// AppKit moves windows below the menu bar's level down out of its way; the tint must stay
    /// exactly where it is put.
    override func constrainFrameRect(_ frameRect: NSRect, to screen: NSScreen?) -> NSRect { frameRect }

    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }

    func setTint(_ color: NSColor, animated: Bool) {
        guard let layer = contentView?.layer else { return }
        CATransaction.begin()
        CATransaction.setAnimationDuration(animated ? 0.15 : 0)
        CATransaction.setDisableActions(!animated)
        layer.backgroundColor = color.cgColor
        CATransaction.commit()
    }
}

/// Keeps one `TintWindow` per display, in the right place and color.
final class TintController {
    private var windows: [CGDirectDisplayID: TintWindow] = [:]
    private var color: NSColor?
    private var mode: HiddenBarMode = .thinLine
    private var placement: TintPlacement = .over
    private var fullscreenDisplays: Set<CGDirectDisplayID> = []
    private var timer: Timer?
    private var flashWindows: [TintWindow] = []
    private var flashGeneration = 0

    init() {
        let nc = NotificationCenter.default
        nc.addObserver(self, selector: #selector(screensChanged),
                       name: NSApplication.didChangeScreenParametersNotification, object: nil)
        let ws = NSWorkspace.shared.notificationCenter
        ws.addObserver(self, selector: #selector(spaceChanged),
                       name: NSWorkspace.activeSpaceDidChangeNotification, object: nil)
        ws.addObserver(self, selector: #selector(spaceChanged),
                       name: NSWorkspace.didActivateApplicationNotification, object: nil)
        // Entering or leaving fullscreen animates for a moment and sends no notification of its own,
        // so look again now and then. Listing windows takes well under a millisecond.
        timer = Timer.scheduledTimer(withTimeInterval: 1.5, repeats: true) { [weak self] _ in
            self?.refreshFullscreen()
        }
        refreshFullscreen()
    }

    /// Shows `color` (already carrying its opacity) on every display, or hides the tint for nil.
    func show(_ color: NSColor?, mode: HiddenBarMode, placement: TintPlacement) {
        let animated = self.color != nil && color != nil && self.placement == placement
        self.color = color
        self.mode = mode
        self.placement = placement
        layout(animated: animated)
    }

    /// Shows a bar of `color` right below the menu bar on every display for `seconds`, then fades
    /// it out. A newer flash replaces an older one at once.
    func flash(_ color: NSColor, seconds: TimeInterval) {
        hideFlash()
        flashGeneration += 1
        let generation = flashGeneration
        for screen in NSScreen.screens {
            let fullscreen = screen.displayID.map { fullscreenDisplays.contains($0) } ?? false
            let frame = TintGeometry.flashFrame(screenFrame: screen.frame, visibleFrame: screen.visibleFrame,
                                                barThickness: NSStatusBar.system.thickness,
                                                fullscreenActive: fullscreen)
            let window = TintWindow(frame: frame)
            window.setFrame(frame, display: false)
            window.setTint(color, animated: false)
            window.alphaValue = 1
            window.orderFrontRegardless()
            flashWindows.append(window)
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + seconds) { [weak self] in
            guard let self, self.flashGeneration == generation else { return }
            let windows = self.flashWindows
            NSAnimationContext.runAnimationGroup({ context in
                context.duration = 0.3
                windows.forEach { $0.animator().alphaValue = 0 }
            }, completionHandler: { [weak self] in
                guard let self, self.flashGeneration == generation else { return }
                self.hideFlash()
            })
        }
    }

    func hideFlash() {
        flashWindows.forEach { $0.orderOut(nil) }
        flashWindows.removeAll()
    }

    @objc private func screensChanged() { layout(animated: false) }

    @objc private func spaceChanged() {
        refreshFullscreen()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { [weak self] in self?.refreshFullscreen() }
    }

    private func refreshFullscreen() {
        let now = Self.displaysWithFullscreenWindow()
        if now != fullscreenDisplays {
            fullscreenDisplays = now
            layout(animated: false)
        }
    }

    private func layout(animated: Bool) {
        var keep = Set<CGDirectDisplayID>()
        if let color {
            for screen in NSScreen.screens {
                guard let display = screen.displayID else { continue }
                var safeTop: CGFloat = 0
                if #available(macOS 12.0, *) { safeTop = screen.safeAreaInsets.top }
                guard let frame = TintGeometry.stripFrame(
                    screenFrame: screen.frame, visibleFrame: screen.visibleFrame,
                    safeAreaTop: safeTop, barThickness: NSStatusBar.system.thickness,
                    fullscreenActive: fullscreenDisplays.contains(display), mode: mode)
                else { continue }
                keep.insert(display)
                let window = windows[display] ?? TintWindow(frame: frame)
                windows[display] = window
                let level = TintWindow.level(for: placement)
                if window.level != level { window.level = level }
                if window.frame != frame { window.setFrame(frame, display: true) }
                window.setTint(color, animated: animated)
                window.orderFrontRegardless()
            }
        }
        for (display, window) in windows where !keep.contains(display) {
            window.orderOut(nil)
            windows[display] = nil
        }
    }

    /// Displays covered by a fullscreen window of another app. Window bounds need no permission.
    private static func displaysWithFullscreenWindow() -> Set<CGDirectDisplayID> {
        guard let info = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements],
                                                    kCGNullWindowID) as? [[String: Any]]
        else { return [] }
        let ownPID = ProcessInfo.processInfo.processIdentifier
        let bounds: [CGRect] = info.compactMap { window in
            guard (window[kCGWindowLayer as String] as? Int) == 0,
                  (window[kCGWindowOwnerPID as String] as? Int32) != ownPID,
                  let dict = window[kCGWindowBounds as String] as? NSDictionary,
                  let rect = CGRect(dictionaryRepresentation: dict as CFDictionary)
            else { return nil }
            return rect
        }
        var result = Set<CGDirectDisplayID>()
        for screen in NSScreen.screens {
            guard let display = screen.displayID else { continue }
            if TintGeometry.isFullscreen(windowBounds: bounds, displayBounds: CGDisplayBounds(display)) {
                result.insert(display)
            }
        }
        return result
    }
}

extension NSScreen {
    var displayID: CGDirectDisplayID? {
        (deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber)?.uint32Value
    }
}
