import AppKit

@main
enum Icon {
    static func main() {
        let path = CommandLine.arguments[1]
        for size in [16, 32, 128, 256, 512] {
            for retina in [1, 2] {
                let suffix = retina == 1 ? "" : "@2x"
                Canvas.png(
                    path + "/icon_\(size)x\(size)\(suffix).png", width: 128, height: 128,
                    scale: CGFloat(size * retina) / 128
                ) { b in
                    draw(b)
                }
            }
        }
    }

    static func draw(_ b: Brush) {
        let squircle = b.path {
            $0.m(42, 12); $0.l(86, 12)
            $0.c(107.5, 12, 116, 20.5, 116, 42)
            $0.l(116, 86); $0.c(116, 107.5, 107.5, 116, 86, 116)
            $0.l(42, 116); $0.c(20.5, 116, 12, 107.5, 12, 86)
            $0.l(12, 42); $0.c(12, 20.5, 20.5, 12, 42, 12)
        }
        b.g.saveGState()
        b.g.setShadow(offset: CGSize(width: 0, height: -2), blur: 4, color: 0x5e231b.ink(0.35))
        b.fill(squircle, 0xfa9d5c)
        b.g.restoreGState()
        b.clip(squircle) {
            let gradient = CGGradient(
                colorsSpace: CGColorSpace(name: CGColorSpace.sRGB),
                colors: [0xffe4a0.ink(), 0xffac5c.ink(), 0xf4784e.ink()] as CFArray,
                locations: [0, 0.58, 1])!
            b.g.drawLinearGradient(gradient, start: pt(64, 12), end: pt(64, 116), options: [])
            b.line(squircle, 0xfff4c9, width: 3, alpha: 0.65)
            b.shadow(at: pt(66, 99), width: 46, height: 10, strength: 1)
            let tail = Cubic(pt(65, 83), pt(113, 95), pt(111, 42), pt(94, 55))
            b.fill(tail.contour(start: 7, end: 3, count: 40), 0x211b2c)
            b.oval(pt(59, 80), 29, 17, 0x211b2c)
            b.group(pt(55, 61), angle: -0.10, x: 1.94, y: 1.94) {
                HeadArt(coat: .ink).draw(
                    b, at: .zero, tilt: 0,
                    expression: Expression(facing: pt(0.13, 0.98), gaze: 0.56), icon: true)
            }
            b.oval(pt(43, 90), 10.2, 8.2, 0x181420)
            b.stroke(0x463644, 1.25) {
                $0.m(39, 97); $0.q(37, 94, 39, 92); $0.m(44, 98); $0.q(42, 95, 44, 93)
            }
            b.stroke(0xba2c49, 2.7) {
                $0.m(82, 95); $0.c(68, 106, 49, 96, 55, 90); $0.c(61, 83, 66, 101, 48, 103)
            }
            YarnArt(yarn: .berry).draw(b, at: pt(87, 87), radius: 16.8, angle: -0.2, thread: false)
            b.group(pt(70, 82), angle: -0.46) {
                b.oval(.zero, 10.2, 7.8, 0x332438)
                b.oval(pt(-0.6, -0.8), 9.8, 7.3, 0x14101c)
                b.stroke(0x463644, 1.15) {
                    $0.m(5.6, -1.8); $0.q(8, -2.1, 9.1, -1.2)
                    $0.m(5.1, 1.8); $0.q(8, 1.3, 8.7, 2.3)
                }
            }
            b.spark(at: pt(91, 33), radius: 7.4, color: 0xfffae7)
            b.spark(at: pt(102, 42), radius: 3.5, color: 0xfff5ce)
        }
    }
}
