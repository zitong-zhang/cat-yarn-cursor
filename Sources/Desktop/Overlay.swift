import AppKit

// Two small transparent windows travel independently. No full-display canvas,
// event tap, cursor hiding, or synthesized input is needed.
final class SpritePanel: NSPanel {
    enum Role { case cat, yarn }
    let sprite: SpriteView
    let role: Role

    override var canBecomeMain: Bool { false }
    override var canBecomeKey: Bool { false }

    // A cursor can touch any edge, even above the visibleFrame in the menu bar.
    override func constrainFrameRect(_ frameRect: NSRect, to screen: NSScreen?) -> NSRect { frameRect }

    init(_ role: Role) {
        self.role = role
        sprite = SpriteView(frame: .zero)
        super.init(
            contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered, defer: false)
        isOpaque = false
        hasShadow = false
        backgroundColor = .clear
        isReleasedWhenClosed = false
        hidesOnDeactivate = false
        isMovable = false
        isExcludedFromWindowsMenu = true
        ignoresMouseEvents = true
        animationBehavior = .none
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
        level = NSWindow.Level(rawValue: NSWindow.Level.statusBar.rawValue + (role == .cat ? 1 : 2))
        sprite.wantsLayer = true
        contentView = sprite
        setAccessibilityElement(false)
        setAccessibilityHidden(true)
    }

    func configure(_ settings: Appearance) {
        sprite.stopSleep()
        let scale = settings.size.scale
        let w = ceil((role == .cat ? 72 : 18) * scale)
        let top = ceil((role == .cat ? 110 : 18) * scale)
        let bottom = ceil((role == .cat ? 30 : 18) * scale)
        setContentSize(NSSize(width: w * 2, height: top + bottom))
        sprite.anchor = pt(w, top)
        sprite.settings = settings
        sprite.invalidateTextures()
    }

    func place(_ point: CGPoint, density: CGFloat) {
        let desired = pt(point.x - sprite.anchor.x, -point.y - (frame.height - sprite.anchor.y))
        let snapped = pt((desired.x * density).rounded() / density, (desired.y * density).rounded() / density)
        if frame.origin != snapped { setFrameOrigin(snapped) }
        // AppKit can align a window boundary to whole points. Preserve the
        // remaining half-point on Retina by drawing it inside the window.
        let adjust = (desired - frame.origin).flippedY
        sprite.adjust(to: adjust)
    }
}

final class SpriteView: NSView {
    override var isFlipped: Bool { true }
    override var isOpaque: Bool { false }
    override func hitTest(_ point: NSPoint) -> NSView? { nil }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { false }

    var settings = Appearance()
    var anchor = CGPoint.zero
    private var residual = CGPoint.zero
    private let nap = SleepFrames()
    private let imageLayer = CALayer()
    private var lastPose: Pose?
    private var lastDensity: CGFloat = 0
    private var lastFrame: Int?
    private var spool = [Int: CGImage]()
    var sleeping: Bool { nap.isShowing }

    func invalidateTextures() {
        lastPose = nil
        lastFrame = nil
        spool.removeAll()
        imageLayer.actions = [
            "contents": NSNull(), "position": NSNull(), "bounds": NSNull(),
            "hidden": NSNull(), "contentsScale": NSNull(),
        ]
        imageLayer.frame = bounds.offsetBy(dx: residual.x, dy: residual.y)
        if imageLayer.superlayer == nil { layer?.addSublayer(imageLayer) }
    }

    func adjust(to offset: CGPoint) {
        guard residual != offset else { return }
        residual = offset
        imageLayer.position = pt(bounds.midX + offset.x, bounds.midY + offset.y)
    }

    func stopSleep() {
        if nap.isShowing {
            nap.stop()
            lastPose = nil
            imageLayer.isHidden = false
        }
    }

    private func render(density: CGFloat, _ draw: (Brush) -> Void) -> CGImage? {
        let width = Int(bounds.width * density)
        let height = Int(bounds.height * density)
        guard width > 0, height > 0,
            let g = CGContext(
                data: nil, width: width, height: height,
                bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!,
                bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue)
        else { return nil }
        g.translateBy(x: 0, y: CGFloat(height))
        g.scaleBy(x: density, y: -density)
        draw(Brush(g))
        return g.makeImage()
    }

    func updateCat(_ pose: Pose, density: CGFloat) {
        if pose.doze > 0.995 && pose.trick == nil && pose.wake == 0, let layer {
            nap.start(on: layer, pose: pose, appearance: settings, density: density, feet: anchor + residual)
            imageLayer.isHidden = nap.isShowing
            if nap.isShowing { return }
        } else {
            stopSleep()
        }
        // Positions are updated at full tracking speed. A fresh drawing at
        // 24–30 fps is enough for paws, eyelids and the hand-animated tail.
        if let lastPose, lastPose.trick == pose.trick, lastDensity == density,
            pose.clock - lastPose.clock < 0.030
        {
            return
        }
        lastPose = pose
        lastDensity = density
        imageLayer.contentsScale = density
        imageLayer.contents = render(density: density) { b in
            CatArt(coat: settings.coat).draw(b, pose: pose, at: anchor, scale: settings.size.scale)
        }
    }

    func updateYarn(_ angle: CGFloat, density: CGFloat) {
        if density != lastDensity {
            lastDensity = density
            spool.removeAll()
            lastFrame = nil
        }
        let step = Int((angle * 24 / turn).rounded())
        guard step != lastFrame else { return }
        lastFrame = step
        if spool[step] == nil {
            spool[step] = render(density: density) { b in
                YarnArt(yarn: settings.yarn).draw(
                    b, at: anchor, radius: 7.6 * settings.size.scale,
                    angle: CGFloat(step) * turn / 24)
            }
        }
        imageLayer.contentsScale = density
        imageLayer.contents = spool[step]
    }
}

final class DesktopCompanion {
    let cat = SpritePanel(.cat)
    let yarn = SpritePanel(.yarn)
    private(set) var motion: Motion?
    private(set) var active = false
    private(set) var appearance = Appearance()
    private var timer: Timer?
    private var monitors: [Any] = []
    private var screens: [(bounds: CGRect, density: CGFloat)] = []
    private var currentRate: Double = 0
    private var lastTick: TimeInterval = 0
    private var lastHotspot: CGPoint?
    private var reduced = false

    func updateScreens() {
        screens = NSScreen.screens.map { ($0.frame.flippedY, $0.backingScaleFactor) }
        lastHotspot = nil
        reduced = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        if active { tick() }
    }

    func set(_ settings: Appearance, suspended: Bool = false) {
        let resized = appearance.size != settings.size
        appearance = settings
        guard settings.visible && !suspended else { stop(); return }
        cat.configure(settings)
        yarn.configure(settings)
        lastHotspot = nil
        if !active {
            active = true
            updateScreens()
            observeMouse()
            cat.orderFrontRegardless()
            yarn.orderFrontRegardless()
        } else {
            if resized { motion = nil }
            tick()
        }
    }

    func stop() {
        active = false
        timer?.invalidate()
        timer = nil
        for token in monitors { NSEvent.removeMonitor(token) }
        monitors.removeAll()
        currentRate = 0
        motion = nil
        lastHotspot = nil
        cat.sprite.stopSleep()
        cat.orderOut(nil)
        yarn.orderOut(nil)
    }

    private func observeMouse() {
        let mask: NSEvent.EventTypeMask = [
            .mouseMoved, .leftMouseDragged, .rightMouseDragged, .otherMouseDragged,
            .leftMouseDown, .leftMouseUp, .rightMouseDown, .otherMouseDown, .scrollWheel,
        ]
        if let global = NSEvent.addGlobalMonitorForEvents(
            matching: mask,
            handler: { [weak self] event in
                self?.observe(event)
            })
        {
            monitors.append(global)
        }
        if let local = NSEvent.addLocalMonitorForEvents(
            matching: mask,
            handler: { [weak self] event in
                self?.observe(event)
                return event
            })
        {
            monitors.append(local)
        }
    }

    private func observe(_ event: NSEvent) {
        guard active else { return }
        let t = ProcessInfo.processInfo.systemUptime
        if let gesture = Self.gesture(for: event) {
            motion?.receive(gesture, at: t)
            if event.type != .scrollWheel || t - lastTick >= 0.024 || currentRate < 30 { tick() }
            return
        }
        guard event.type != .scrollWheel else { return }
        let p = NSEvent.mouseLocation.flippedY
        if lastHotspot != p, let display = screen(at: p) {
            // No spring and no waiting for the next drawing pass.
            yarn.place(p, density: display.density)
            lastHotspot = p
        }
        if currentRate < 55 { tick() }
    }

    static func gesture(for event: NSEvent) -> Gesture? {
        switch event.type {
        case .leftMouseDown: return event.modifierFlags.contains(.control) ? .rightDown : .leftDown
        case .leftMouseUp: return .leftUp
        case .rightMouseDown: return .rightDown
        case .otherMouseDown: return event.buttonNumber == 2 ? .middleDown : nil
        case .scrollWheel:
            guard event.momentumPhase.isEmpty else { return nil }
            let delta =
                abs(event.scrollingDeltaY) >= abs(event.scrollingDeltaX)
                ? event.scrollingDeltaY : event.scrollingDeltaX
            return abs(delta) > 0.01 ? .wheel(delta) : nil
        default: return nil
        }
    }

    private func screen(at p: CGPoint) -> (bounds: CGRect, density: CGFloat)? {
        screens.first { $0.bounds.contains(p) }
            ?? screens.min { (p.limited(to: $0.bounds) - p).length < (p.limited(to: $1.bounds) - p).length }
    }

    private func schedule(_ rate: Double) {
        guard currentRate != rate else { return }
        timer?.invalidate()
        currentRate = rate
        let timer = Timer(timeInterval: 1 / rate, repeats: true) { [weak self] _ in self?.tick() }
        timer.tolerance = rate <= 5 ? 0.035 : 0.001
        self.timer = timer
        RunLoop.main.add(timer, forMode: .common)
    }

    private func tick() {
        guard active else { return }
        let pointer = NSEvent.mouseLocation.flippedY
        guard let display = screen(at: pointer) else { return }
        let now = ProcessInfo.processInfo.systemUptime
        lastTick = now
        var game =
            motion ?? Motion(pointer: pointer, screen: display.bounds, scale: appearance.size.scale, now: now)
        game.playful = appearance.playful
        game.reduced = reduced
        if NSEvent.pressedMouseButtons & 1 == 0 { game.releaseLostButton(at: now) }
        game.step(to: pointer, screen: display.bounds, now: now)
        motion = game
        if lastHotspot != pointer {
            yarn.place(pointer, density: display.density)
            lastHotspot = pointer
        }
        cat.place(game.cat, density: display.density)
        cat.sprite.updateCat(game.pose, density: display.density)
        yarn.sprite.updateYarn(reduced ? 0 : game.yarnRotation, density: display.density)
        schedule(cat.sprite.sleeping ? 3 : game.rate)
    }
}
