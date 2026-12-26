import AppKit
import ServiceManagement

// Runs the real AppKit controls offscreen. The desktop pointer, application
// preferences, accessibility permission and system login items are untouched.
@main enum PanelTests {
    static func check(_ ok: @autoclosure () -> Bool, _ what: String) {
        if !ok() { print("Failed: " + what); exit(1) }
    }

    static func main() {
        let app = NSApplication.shared
        app.setActivationPolicy(.accessory)
        let suite = "YarnCat.UITests." + UUID().uuidString
        let store = UserDefaults(suiteName: suite)!
        defer { store.removePersistentDomain(forName: suite) }
        let original = SMAppService.mainApp.status
        let settings = SettingsController(Appearance())
        let panel = NSPanel(
            contentRect: CGRect(origin: .zero, size: SettingsController.panelSize),
            styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        panel.isReleasedWhenClosed = false
        let cat = SpritePanel(.cat)
        let ball = SpritePanel(.yarn)
        let panels = [cat, ball]
        for item in panels {
            check(!item.canBecomeKey && !item.canBecomeMain, "never accepts focus")
            check(item.ignoresMouseEvents && item.sprite.hitTest(.zero) == nil, "click-through")
            check(item.collectionBehavior.contains([.canJoinAllSpaces, .fullScreenAuxiliary]), "Spaces")
            check(!item.isOpaque && !item.hasShadow, "transparent")
        }
        let click = NSEvent.mouseEvent(
            with: .leftMouseDown, location: .zero, modifierFlags: .control,
            timestamp: 0, windowNumber: 0, context: nil, eventNumber: 0, clickCount: 1, pressure: 1)!
        if case .rightDown? = DesktopCompanion.gesture(for: click) {} else { check(false, "Control-click") }
        let wheel = CGEvent(
            scrollWheelEvent2Source: nil, units: .line, wheelCount: 1, wheel1: -1, wheel2: 0, wheel3: 0)!
        if case let .wheel(delta)? = DesktopCompanion.gesture(for: NSEvent(cgEvent: wheel)!) {
            check(delta < 0, "wheel direction")
        } else {
            check(false, "wheel")
        }
        panel.contentViewController = settings
        settings.onChange = { value in
            value.save(to: store)
            for item in panels { item.configure(value) }
        }
        settings.view.layoutSubtreeIfNeeded()
        let buttons = settings.view.subviews.compactMap { $0 as? ArtButton }
        let toggles = settings.view.subviews.compactMap { $0 as? NSSwitch }
        check(toggles.count == 3, "switches")
        func select(_ label: String) {
            guard let button = buttons.first(where: { $0.title == label }) else {
                print("Missing " + label); exit(1)
            }
            check(button.sendAction(button.action, to: button.target), label)
        }
        for coat in Coat.allCases {
            select("猫咪 " + coat.title)
            for yarn in Yarn.allCases {
                select("毛球 " + yarn.title)
                let live = settings.stage.settings
                check(live.coat == coat && live.yarn == yarn, "instant preview")
                check(cat.sprite.settings == live && ball.sprite.settings == live, "desktop style")
                check(Appearance.read(from: store) == live, "saved pair")
                cat.sprite.updateCat(Pose(), density: 2)
                ball.sprite.updateYarn(0, density: 2)
            }
        }
        for size in PetSize.allCases {
            select(size.title)
            check(settings.stage.settings.size == size, "preview size")
            check(cat.frame.width == 2 * ceil(72 * size.scale), "panel resized")
            for point in [pt(0, -982), pt(1511.5, -981.5), pt(-1850, -0.25), pt(-10, 1066)] {
                ball.place(point, density: 2)
                let center = pt(ball.frame.midX, -ball.frame.midY)
                check((center - point).length < 1.5, "hotspot remains near screen edge")
            }
            var p = Pose()
            p.sit = 1
            p.lie = 1
            p.doze = 1
            cat.sprite.updateCat(p, density: 2)
            check(cat.sprite.sleeping, "sleep compositor started")
            cat.sprite.updateCat(Pose(), density: 2)
            check(!cat.sprite.sleeping, "sleep compositor stopped")
        }
        for demo in Demo.allCases {
            select("预览" + demo.rawValue)
            check(settings.stage.demo == demo, "demo selection")
        }
        let before = settings.settings
        select("随机搭配")
        check(before.coat != settings.settings.coat && before.yarn != settings.settings.yarn, "shuffle")
        for index in [0, 1] {
            let toggle = toggles[index]
            let was = settings.settings
            check(toggle.sendAction(toggle.action, to: toggle.target), "toggle")
            check(settings.settings != was, "setting changed")
            check(toggle.sendAction(toggle.action, to: toggle.target), "restore")
            check(settings.settings == was, "setting restored")
        }
        select("玩法说明")
        guard let page = settings.view.subviews.last as? PaperView,
            let back = page.subviews.compactMap({ $0 as? ArtButton }).first
        else {
            print("No help page"); exit(1)
        }
        check(back.sendAction(back.action, to: back.target) && !settings.stage.isHidden, "help returns")
        check(original == SMAppService.mainApp.status, "no change to login status")
        settings.stage.stop()
        panel.close()
        print("Passed AppKit controls, 49 combinations, 4 sizes, 6 demos, preferences and overlay checks.")
    }
}
