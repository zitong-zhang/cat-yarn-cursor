import AppKit

final class PlayView: NSView {
    override var isFlipped: Bool { true }
    var settings = Appearance() {
        didSet {
            if oldValue.size != settings.size || oldValue.yarn != settings.yarn {
                window?.invalidateCursorRects(for: self)
                interactive?.scale = Playground.scale(for: settings.size)
            }
            if !settings.playful && [.hearts, .meow].contains(demo) { select(.chase) }
            needsDisplay = true
        }
    }
    private(set) var demo = Demo.chase
    private var background: NSImage?
    private var interactive: Motion?
    private var t0: CGFloat = 0
    private var timer: Timer?
    private var tracking: NSTrackingArea?
    private var point = CGPoint.zero
    private var reduced = false
    private var now: CGFloat { ProcessInfo.processInfo.systemUptime }

    func select(_ mode: Demo) {
        demo = mode
        t0 = now
        interactive = nil
        needsDisplay = true
    }

    func start() {
        stop()
        reduced = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        select(demo)
        let timer = Timer(timeInterval: 1.0 / 30, repeats: true) { [weak self] _ in
            self?.advance()
        }
        timer.tolerance = 0.003
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    func stop() {
        timer?.invalidate()
        timer = nil
        interactive = nil
    }

    private func advance() {
        if var motion = interactive {
            motion.reduced = reduced
            motion.playful = settings.playful
            if NSEvent.pressedMouseButtons & 1 == 0 { motion.releaseLostButton(at: now) }
            motion.step(to: point, screen: bounds, now: now)
            interactive = motion
        }
        needsDisplay = true
    }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let tracking { removeTrackingArea(tracking) }
        let area = NSTrackingArea(
            rect: .zero,
            options: [
                .mouseEnteredAndExited, .inVisibleRect, .mouseMoved,
                .activeAlways, .enabledDuringMouseDrag,
            ],
            owner: self, userInfo: nil)
        addTrackingArea(area)
        tracking = area
    }

    override func resetCursorRects() {
        super.resetCursorRects()
        let yarn = settings.yarn
        let r = 8.45 * Playground.scale(for: settings.size)
        let image = NSImage(size: CGSize(width: 48, height: 48), flipped: true) { _ in
            guard let g = NSGraphicsContext.current?.cgContext else { return false }
            YarnArt(yarn: yarn).draw(Brush(g), at: pt(24, 24), radius: r)
            return true
        }
        addCursorRect(bounds, cursor: NSCursor(image: image, hotSpot: pt(24, 24)))
    }

    private func play(_ event: NSEvent) {
        point = convert(event.locationInWindow, from: nil).limited(to: bounds)
        if interactive == nil {
            interactive = Motion(
                pointer: point, screen: bounds, scale: Playground.scale(for: settings.size), now: now)
        }
        if let input = DesktopCompanion.gesture(for: event) { interactive?.receive(input, at: now) }
        advance()
    }

    override func mouseEntered(with event: NSEvent) { play(event) }
    override func mouseMoved(with event: NSEvent) { play(event) }
    override func mouseDown(with event: NSEvent) { play(event) }
    override func mouseDragged(with event: NSEvent) { play(event) }
    override func mouseUp(with event: NSEvent) {
        if bounds.contains(convert(event.locationInWindow, from: nil)) { play(event) } else { interactive = nil }
    }
    override func rightMouseDown(with event: NSEvent) { play(event) }
    override func otherMouseDown(with event: NSEvent) { play(event) }
    override func scrollWheel(with event: NSEvent) { play(event) }
    override func mouseExited(with event: NSEvent) { interactive = nil; t0 = now }

    override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()
        background = nil
        needsDisplay = true
    }

    override func draw(_ dirtyRect: NSRect) {
        guard let context = NSGraphicsContext.current?.cgContext else { return }
        if background == nil {
            let night = effectiveAppearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
            background = NSImage(size: bounds.size, flipped: true) { rect in
                guard let g = NSGraphicsContext.current?.cgContext else { return false }
                Room(night: night).draw(Brush(g), size: rect.size)
                return true
            }
        }
        background?.draw(
            in: bounds, from: .zero, operation: .sourceOver, fraction: 1, respectFlipped: true, hints: nil)
        let brush = Brush(context)
        if let live = interactive {
            Playground(
                cat: live.cat, yarn: live.ball, scale: live.scale, angle: live.yarnRotation,
                pose: live.pose
            ).draw(brush, appearance: settings, showBall: false)
        } else {
            Playground.demo(demo, time: max(0, now - t0), size: settings.size, reduced: reduced)
                .draw(brush, appearance: settings)
        }
    }
}
