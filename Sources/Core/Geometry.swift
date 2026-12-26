import Foundation

let turn: CGFloat = 2 * .pi

@inline(__always) func clamp(_ x: CGFloat, _ lo: CGFloat = 0, _ hi: CGFloat = 1) -> CGFloat {
    max(lo, min(hi, x))
}

@inline(__always) func mix(_ a: CGFloat, _ b: CGFloat, _ t: CGFloat) -> CGFloat {
    a + (b - a) * t
}

func smooth(_ a: CGFloat, _ b: CGFloat, _ x: CGFloat) -> CGFloat {
    let t = clamp((x - a) / (b - a))
    return t * t * (3 - 2 * t)
}

func envelope(_ x: CGFloat, _ a: CGFloat, _ b: CGFloat, _ c: CGFloat, _ d: CGFloat) -> CGFloat {
    smooth(a, b, x) * (1 - smooth(c, d, x))
}

func shortArc(_ x: CGFloat) -> CGFloat { atan2(sin(x), cos(x)) }

func pt(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x, y: y) }

extension CGPoint {
    static func + (a: Self, b: Self) -> Self { pt(a.x + b.x, a.y + b.y) }
    static func - (a: Self, b: Self) -> Self { pt(a.x - b.x, a.y - b.y) }
    static func * (a: Self, b: CGFloat) -> Self { pt(a.x * b, a.y * b) }
    var length: CGFloat { hypot(x, y) }
    var angle: CGFloat { atan2(y, x) }
    func lerp(_ other: Self, _ t: CGFloat) -> Self { self + (other - self) * t }
    func limited(to r: CGRect) -> Self {
        pt(clamp(x, r.minX, r.maxX), clamp(y, r.minY, r.maxY))
    }
    func capped(_ distance: CGFloat) -> Self {
        let m = length
        return m > distance ? self * (distance / m) : self
    }
    var flippedY: Self { pt(x, -y) }
}

extension CGRect {
    var flippedY: Self { CGRect(x: minX, y: -maxY, width: width, height: height) }
}

// CGFloat-only overloads keep the numeric expressions in the rig unambiguous.
func wave(_ phase: CGFloat) -> CGFloat { sin(phase) }
func cosine(_ phase: CGFloat) -> CGFloat { cos(phase) }
