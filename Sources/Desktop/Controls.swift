import AppKit

extension NSColor {
    static func adaptive(_ light: Int, _ dark: Int) -> NSColor {
        NSColor(name: nil) { appearance in
            let isDark = appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
            return NSColor(cgColor: (isDark ? dark : light).ink())!
        }
    }

    static let paper = adaptive(0xfffcf7, 0x25232b)
    static let titleInk = adaptive(0x372b29, 0xfff8e9)
    static let noteInk = adaptive(0x7a6966, 0xcabdb9)
    static let paprika = adaptive(0xb7492a, 0xffae8a)
    static let accentFill = adaptive(0xffe6d1, 0x633d36)
    static let separatorInk = adaptive(0xeadfd4, 0x514952)
    static let softFill = adaptive(0xf4ede4, 0x393641)
}

final class PaperView: NSView {
    override var isFlipped: Bool { true }
    override func draw(_ dirtyRect: NSRect) {
        NSColor.paper.setFill()
        bounds.fill()
    }
}

final class RuleView: NSView {
    override func draw(_ dirtyRect: NSRect) {
        NSColor.separatorInk.setFill()
        bounds.fill()
    }
}

final class ArtButton: NSButton {
    enum Decoration {
        case word(String), cat(Coat), yarn(Yarn), link(String, String)
    }
    var onClick: () -> Void
    let decoration: Decoration
    var chosen = false {
        didSet {
            needsDisplay = true
            setAccessibilityValue(chosen ? "已选中" : nil)
        }
    }
    private var hover = false { didSet { needsDisplay = true } }
    private var track: NSTrackingArea?

    init(_ decoration: Decoration, label: String, frame: NSRect, action: @escaping () -> Void) {
        self.decoration = decoration
        self.onClick = action
        super.init(frame: frame)
        title = label
        setAccessibilityLabel(label)
        setButtonType(.momentaryChange)
        isBordered = false
        focusRingType = .exterior
        target = self
        self.action = #selector(clickArt)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    @objc private func clickArt() { onClick() }
    override var isFlipped: Bool { true }
    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let track { removeTrackingArea(track) }
        let area = NSTrackingArea(
            rect: .zero,
            options: [.mouseEnteredAndExited, .activeAlways, .inVisibleRect], owner: self, userInfo: nil)
        addTrackingArea(area)
        track = area
    }
    override func mouseEntered(with event: NSEvent) { hover = true }
    override func mouseExited(with event: NSEvent) { hover = false }

    override var focusRingMaskBounds: NSRect { bounds }
    override func drawFocusRingMask() {
        NSBezierPath(roundedRect: bounds, xRadius: 9, yRadius: 9).fill()
    }
    override func draw(_ dirtyRect: NSRect) {
        guard let ctx = NSGraphicsContext.current?.cgContext else { return }
        let b = Brush(ctx)
        ctx.saveGState()
        defer { ctx.restoreGState() }
        if !isEnabled { ctx.setAlpha(0.39) }
        let center = pt(bounds.midX, bounds.midY)
        let shape = NSBezierPath(roundedRect: bounds.insetBy(dx: 1, dy: 1), xRadius: 9, yRadius: 9)
        if chosen || (hover && isEnabled) || isHighlighted {
            (chosen ? NSColor.accentFill : NSColor.softFill).setFill()
            shape.fill()
        }
        if isHighlighted {
            ctx.translateBy(x: center.x * 0.057, y: center.y * 0.057)
            ctx.scaleBy(x: 0.943, y: 0.943)
        }

        func ring() {
            if chosen {
                NSColor.paprika.setStroke()
                shape.lineWidth = 1.45
                shape.stroke()
            }
        }
        switch decoration {
        case let .cat(coat):
            ring()
            b.group(center + pt(0, 4.5), x: 0.87, y: 0.87) {
                HeadArt(coat: coat).draw(
                    b, at: .zero, tilt: chosen ? -0.09 : 0,
                    expression: Expression(gaze: 0.05), icon: true)
            }
        case let .yarn(yarn):
            ring()
            YarnArt(yarn: yarn).draw(b, at: center, radius: 12.5, thread: false)
        case let .word(word):
            wordLabel(
                word, center: center, weight: chosen ? .semibold : .medium,
                color: chosen ? .paprika : .titleInk)
        case let .link(symbol, title):
            let tint = hover ? NSColor.paprika : .noteInk
            let attributes: [NSAttributedString.Key: Any] = [
                .font: NSFont.systemFont(ofSize: 12.5, weight: .medium),
                .foregroundColor: tint,
            ]
            let word = title as NSString
            let size = word.size(withAttributes: attributes)
            let left = center.x - (size.width + 19) / 2
            if let image = NSImage(systemSymbolName: symbol, accessibilityDescription: nil)?
                .withSymbolConfiguration(.init(paletteColors: [tint]))
            {
                image.draw(
                    in: CGRect(x: left, y: center.y - 7, width: 14, height: 14), from: .zero,
                    operation: .sourceOver, fraction: 1, respectFlipped: true, hints: nil)
            }
            word.draw(at: pt(left + 19, center.y - size.height * 0.5), withAttributes: attributes)
        }
    }

    private func wordLabel(_ word: String, center: CGPoint, weight: NSFont.Weight, color: NSColor) {
        let attrs: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: 12.5, weight: weight),
            .foregroundColor: color,
        ]
        let s = word as NSString
        let size = s.size(withAttributes: attrs)
        s.draw(at: center - pt(size.width / 2, size.height / 2), withAttributes: attrs)
    }
}
