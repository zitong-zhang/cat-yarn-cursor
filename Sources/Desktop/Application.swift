import AppKit

final class Application: NSObject, NSApplicationDelegate, NSPopoverDelegate, NSWindowDelegate {
    private let defaults: UserDefaults
    private(set) var settings: Appearance
    private(set) var menuItem: NSStatusItem!
    let companion = DesktopCompanion()
    let popover = NSPopover()
    let controls: SettingsController
    private var fallback: NSWindow?
    private var asleep = false
    private var inactiveSession = false
    private var inSettings = false
    private static let introduced = "didShowSettings.v1"

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        settings = Appearance.read(from: defaults)
        controls = SettingsController(settings)
        super.init()
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        menuItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let button = menuItem.button {
            button.image = Self.menuGlyph()
            button.setAccessibilityLabel("毛球与猫")
            button.toolTip = "毛球与猫 · 点按设置，右键快速隐藏或退出"
            button.target = self
            button.action = #selector(menuClicked)
            button.sendAction(on: [.leftMouseUp, .rightMouseUp])
        }
        controls.onChange = { [weak self] in self?.save($0) }
        controls.onQuit = { NSApp.terminate(nil) }
        popover.delegate = self
        popover.behavior = .transient
        popover.animates = false
        popover.contentSize = SettingsController.panelSize
        popover.contentViewController = controls

        let wc = NSWorkspace.shared.notificationCenter
        wc.addObserver(self, selector: #selector(sleep), name: NSWorkspace.screensDidSleepNotification, object: nil)
        wc.addObserver(self, selector: #selector(awaken), name: NSWorkspace.screensDidWakeNotification, object: nil)
        wc.addObserver(
            self, selector: #selector(lockSession), name: NSWorkspace.sessionDidResignActiveNotification,
            object: nil)
        wc.addObserver(
            self, selector: #selector(unlockSession), name: NSWorkspace.sessionDidBecomeActiveNotification,
            object: nil)
        wc.addObserver(
            self, selector: #selector(screensChanged),
            name: NSWorkspace.accessibilityDisplayOptionsDidChangeNotification, object: nil)
        NotificationCenter.default.addObserver(
            self, selector: #selector(screensChanged),
            name: NSApplication.didChangeScreenParametersNotification, object: nil)
        refresh()
        let firstRun = !defaults.bool(forKey: Self.introduced)
        defaults.set(true, forKey: Self.introduced)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) { [weak self] in
            guard let self else { return }
            // AppKit can report isVisible even for status items parked just offscreen.
            // Do not leave an invisible process without a way to open its controls.
            if !self.hasAnchor { self.enableDock() }
            if firstRun && !self.inSettings { self.showSettings() }
        }
    }

    private var hasAnchor: Bool {
        guard let host = menuItem?.button?.window else { return false }
        return host.isVisible && host.frame.width > 1
            && NSScreen.screens.contains {
                $0.frame.intersects(host.frame)
            }
    }

    private func enableDock() {
        guard NSApp.activationPolicy() != .regular else { return }
        NSApp.setActivationPolicy(.regular)
        let bar = NSMenu()
        let first = bar.addItem(withTitle: "毛球与猫", action: nil, keyEquivalent: "")
        first.submenu = quickMenu()
        NSApp.mainMenu = bar
    }

    func applicationDockMenu(_ sender: NSApplication) -> NSMenu? { quickMenu(includeQuit: false) }

    func applicationDidResignActive(_ notification: Notification) {
        // Close the standalone settings panel just like a transient popover.
        // Otherwise the cat could stay paused behind a hidden settings window.
        if NSApp.modalWindow == nil { fallback?.close() }
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        if let fallback { fallback.makeKeyAndOrderFront(nil) } else if menuItem != nil { showSettings() }
        return true
    }

    func applicationWillTerminate(_ notification: Notification) {
        companion.stop()
        controls.stage.stop()
        NSWorkspace.shared.notificationCenter.removeObserver(self)
        NotificationCenter.default.removeObserver(self)
        if let menuItem { NSStatusBar.system.removeStatusItem(menuItem) }
    }

    @objc private func sleep() { asleep = true; refresh() }
    @objc private func awaken() { asleep = false; companion.updateScreens(); refresh() }
    @objc private func lockSession() { inactiveSession = true; refresh() }
    @objc private func unlockSession() { inactiveSession = false; refresh() }
    @objc private func screensChanged() { companion.updateScreens() }

    private func save(_ new: Appearance) {
        settings = new
        new.save(to: defaults)
        if controls.settings != new { controls.sync(new) }
        NSApp.mainMenu?.items.first?.submenu?.items.first?.title = new.visible ? "隐藏猫咪和毛球" : "显示猫咪和毛球"
        refresh()
    }

    private func refresh() {
        companion.set(settings, suspended: asleep || inactiveSession || inSettings)
        if (asleep || inactiveSession) && inSettings {
            popover.performClose(nil)
            fallback?.close()
        }
        menuItem?.button?.appearsDisabled = !settings.visible
    }

    @objc private func menuClicked() {
        if inSettings {
            popover.performClose(nil)
            fallback?.close()
            return
        }
        let event = NSApp.currentEvent
        if event?.type == .rightMouseUp || event?.modifierFlags.contains(.control) == true {
            showQuickMenu()
        } else {
            showSettings()
        }
    }

    @objc private func toggle() {
        var updated = settings
        updated.visible.toggle()
        save(updated)
    }

    private func quickMenu(includeQuit: Bool = true) -> NSMenu {
        let menu = NSMenu()
        let hide = menu.addItem(
            withTitle: settings.visible ? "隐藏猫咪和毛球" : "显示猫咪和毛球",
            action: #selector(toggle), keyEquivalent: "")
        hide.target = self
        let preferences = menu.addItem(withTitle: "配色与设置…", action: #selector(showSettings), keyEquivalent: ",")
        preferences.target = self
        if includeQuit {
            menu.addItem(.separator())
            menu.addItem(withTitle: "退出毛球与猫", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        }
        return menu
    }

    private func showQuickMenu() {
        menuItem.menu = quickMenu()
        menuItem.button?.performClick(nil)
        menuItem.menu = nil
    }

    @objc func showSettings() {
        guard !inSettings, !asleep, !inactiveSession else { return }
        inSettings = true
        refresh()
        NSApp.activate(ignoringOtherApps: true)
        if let button = menuItem.button, hasAnchor {
            popover.contentViewController = controls
            popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
            if popover.isShown { return }
        }
        // A full menu bar can push the icon behind a camera housing.
        popover.contentViewController = nil
        enableDock()
        let win = NSWindow(
            contentRect: CGRect(origin: .zero, size: SettingsController.panelSize),
            styleMask: [.titled, .closable], backing: .buffered, defer: false)
        win.title = "毛球与猫"
        win.titleVisibility = .hidden
        win.titlebarAppearsTransparent = true
        win.backgroundColor = .paper
        win.hidesOnDeactivate = false
        win.contentViewController = controls
        win.isReleasedWhenClosed = false
        win.delegate = self
        win.center()
        fallback = win
        win.makeKeyAndOrderFront(nil)
        win.makeFirstResponder(nil)
    }

    func windowWillClose(_ notification: Notification) {
        fallback?.contentViewController = nil
        fallback = nil
        settingsClosed()
    }

    func popoverDidClose(_ notification: Notification) { settingsClosed() }

    private func settingsClosed() {
        inSettings = false
        controls.stage.stop()
        refresh()
    }

    static func menuGlyph() -> NSImage {
        let image = NSImage(size: CGSize(width: 21, height: 18), flipped: true) { _ in
            guard let g = NSGraphicsContext.current?.cgContext else { return false }
            let b = Brush(g)
            let silhouette = b.path {
                $0.m(2, 9); $0.q(1.2, -1, 3.5, 1.2); $0.l(7.6, 4.4)
                $0.q(10.5, 3.8, 13.4, 4.4); $0.l(17.5, 1.2)
                $0.q(19.8, -1, 19, 9); $0.c(20.4, 19.5, 0.6, 19.5, 2, 9)
            }
            b.fill(silhouette, 0x000000)
            for x: CGFloat in [7.1, 13.9] {
                g.setBlendMode(.clear); b.oval(pt(x, 10.1), 2.27, 2.57, 0)
                g.setBlendMode(.normal); b.oval(pt(x, 10.1), 0.89, 1.54, 0)
            }
            return true
        }
        image.isTemplate = true
        return image
    }
}
