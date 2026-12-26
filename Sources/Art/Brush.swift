import AppKit
import CoreText

extension Int {
    func ink(_ opacity: CGFloat = 1) -> CGColor {
        CGColor(
            srgbRed: CGFloat(self >> 16 & 255) / 255,
            green: CGFloat(self >> 8 & 255) / 255,
            blue: CGFloat(self & 255) / 255, alpha: opacity)
    }

    func tinted(_ color: Int, _ t: CGFloat) -> Int {
        func channel(_ shift: Int) -> Int {
            let a = CGFloat((self >> shift) & 255)
            let b = CGFloat((color >> shift) & 255)
            return Int(mix(a, b, clamp(t)).rounded()) << shift
        }
        return channel(16) | channel(8) | channel(0)
    }
}

extension CGMutablePath {
    func m(_ x: CGFloat, _ y: CGFloat) { move(to: pt(x, y)) }
    func l(_ x: CGFloat, _ y: CGFloat) { addLine(to: pt(x, y)) }
    func q(_ a: CGFloat, _ b: CGFloat, _ x: CGFloat, _ y: CGFloat) {
        addQuadCurve(to: pt(x, y), control: pt(a, b))
    }
    func c(_ a: CGFloat, _ b: CGFloat, _ u: CGFloat, _ v: CGFloat, _ x: CGFloat, _ y: CGFloat) {
        addCurve(to: pt(x, y), control1: pt(a, b), control2: pt(u, v))
    }
}

struct Brush {
    let g: CGContext

    init(_ ctx: CGContext) {
        g = ctx
        ctx.setLineJoin(.round)
        ctx.setLineCap(.round)
    }

    func group(
        _ location: CGPoint = .zero, angle: CGFloat = 0, x: CGFloat = 1, y: CGFloat = 1,
        alpha: CGFloat? = nil, _ work: () -> Void
    ) {
        g.saveGState()
        g.translateBy(x: location.x, y: location.y)
        if angle != 0 { g.rotate(by: angle) }
        g.scaleBy(x: x, y: y)
        if let alpha { g.setAlpha(alpha) }
        work()
        g.restoreGState()
    }

    func fill(_ path: CGPath, _ color: Int, alpha: CGFloat = 1) {
        g.addPath(path)
        g.setFillColor(color.ink(alpha))
        g.fillPath()
    }

    func line(_ path: CGPath, _ color: Int, width: CGFloat = 1, alpha: CGFloat = 1) {
        g.addPath(path)
        g.setLineWidth(width)
        g.setStrokeColor(color.ink(alpha))
        g.strokePath()
    }

    func path(_ draw: (CGMutablePath) -> Void) -> CGPath {
        let p = CGMutablePath()
        draw(p)
        return p
    }

    func stroke(_ color: Int, _ width: CGFloat, _ alpha: CGFloat = 1, _ draw: (CGMutablePath) -> Void) {
        line(path(draw), color, width: width, alpha: alpha)
    }

    func oval(_ at: CGPoint, _ rx: CGFloat, _ ry: CGFloat, _ color: Int, _ alpha: CGFloat = 1) {
        g.setFillColor(color.ink(alpha))
        g.fillEllipse(in: CGRect(x: at.x - rx, y: at.y - ry, width: rx * 2, height: ry * 2))
    }

    func clip(_ shape: CGPath, _ work: () -> Void) {
        g.saveGState()
        g.addPath(shape)
        g.clip()
        work()
        g.restoreGState()
    }

    static let shadowGradient = CGGradient(
        colorsSpace: CGColorSpace(name: CGColorSpace.sRGB),
        colors: [0x161122.ink(0.22), 0x161122.ink(0.09), 0x161122.ink(0)] as CFArray,
        locations: [0, 0.52, 1])!

    func shadow(at p: CGPoint, width: CGFloat, height: CGFloat, strength: CGFloat) {
        group(p, x: width, y: height, alpha: strength) {
            g.drawRadialGradient(
                Self.shadowGradient, startCenter: .zero, startRadius: 0,
                endCenter: .zero, endRadius: 1, options: [])
        }
    }

    func text(
        _ string: String, at p: CGPoint, size: CGFloat, color: Int, weight: NSFont.Weight = .bold,
        outline: CGFloat = 0
    ) {
        let base = NSFont.systemFont(ofSize: size, weight: weight)
        let font =
            base.fontDescriptor.withDesign(.rounded)
            .flatMap { NSFont(descriptor: $0, size: size) } ?? base
        var attrs: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: NSColor(cgColor: color.ink())!]
        if outline > 0 {
            attrs[.strokeColor] = NSColor.white.withAlphaComponent(0.87)
            attrs[.strokeWidth] = -outline
        }
        let line = CTLineCreateWithAttributedString(NSAttributedString(string: string, attributes: attrs))
        let bounds = CTLineGetBoundsWithOptions(line, [.useGlyphPathBounds])
        group(p, y: -1) {
            g.textMatrix = .identity
            g.textPosition = pt(-bounds.midX, -bounds.midY)
            CTLineDraw(line, g)
        }
    }

    func spark(at p: CGPoint, radius: CGFloat, color: Int) {
        group(p, x: radius, y: radius) {
            fill(
                path {
                    $0.m(0, -1.2)
                    $0.q(0.14, -0.13, 1, 0)
                    $0.q(0.14, 0.13, 0, 1.2)
                    $0.q(-0.14, 0.13, -1, 0)
                    $0.q(-0.14, -0.13, 0, -1.2)
                }, color)
        }
    }
}

struct Cubic {
    let a: CGPoint
    let b: CGPoint
    let c: CGPoint
    let d: CGPoint

    init(_ a: CGPoint, _ b: CGPoint, _ c: CGPoint, _ d: CGPoint) {
        self.a = a; self.b = b; self.c = c; self.d = d
    }

    func position(_ t: CGFloat) -> CGPoint {
        let u = 1 - t
        let start = a * (u * u * u) + b * (3 * t * u * u)
        let end = c * (3 * u * t * t) + d * (t * t * t)
        return start + end
    }

    func normal(_ t: CGFloat) -> CGPoint {
        let u = 1 - t
        let tangent = (b - a) * (u * u) + (c - b) * (2 * u * t) + (d - c) * (t * t)
        return pt(-tangent.y, tangent.x) * (1 / max(0.001, tangent.length))
    }

    // Vary the width along the actual curve so the tip arcs without stretching
    // a sprite. The returned contour also clips tabby rings and white socks.
    func contour(start: CGFloat, end: CGFloat, count: Int = 13) -> CGPath {
        let path = CGMutablePath()
        var back: [CGPoint] = []
        back.reserveCapacity(count + 1)
        for i in 0...count {
            let t = CGFloat(i) / CGFloat(count)
            let axis = normal(t) * mix(start, end, t)
            let p = position(t)
            if i == 0 { path.move(to: p + axis) } else { path.addLine(to: p + axis) }
            back.append(p - axis)
        }
        let theta = normal(1).angle
        path.addArc(center: d, radius: end, startAngle: theta, endAngle: theta - .pi, clockwise: true)
        for p in back.reversed() { path.addLine(to: p) }
        let base = normal(0).angle
        path.addArc(center: a, radius: start, startAngle: base - .pi, endAngle: base - turn, clockwise: true)
        path.closeSubpath()
        return path
    }
}

extension Brush {
    func rect(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ color: Int, radius: CGFloat = 0) {
        fill(
            CGPath(
                roundedRect: CGRect(x: x, y: y, width: w, height: h),
                cornerWidth: radius, cornerHeight: radius, transform: nil), color)
    }
}
