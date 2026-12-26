import AppKit

// A small play space in the settings window. The desktop has no scenery.
struct Room {
    let night: Bool

    private func tint(_ day: Int, _ dusk: Int) -> Int { night ? dusk : day }

    func draw(_ b: Brush, size: CGSize) {
        let window = CGPath(
            roundedRect: CGRect(origin: .zero, size: size), cornerWidth: 15,
            cornerHeight: 15, transform: nil)
        b.clip(window) {
            b.group(x: size.width / 360, y: size.height / 148) {
                let wall = tint(0xffe9c9, 0x444469)
                let floor = tint(0xf2c697, 0x7c5c65)
                b.rect(0, 0, 360, 148, wall)
                b.rect(0, 89, 360, 12, tint(0xe4a774, 0x886265))
                b.rect(0, 90.6, 360, 7.4, tint(0xffedcc, 0xb38272))
                b.rect(0, 101, 360, 47, floor)
                let seams = tint(0xda9f6d, 0x5b4559)
                b.stroke(seams, 1.05, 0.57) { p in
                    p.m(0, 116); p.l(360, 116)
                    p.m(0, 137); p.l(360, 137)
                    for x: CGFloat in [-24, 69, 176, 259, 365] {
                        p.m(x, 101); p.l(x + (x - 180) * 0.05, 116)
                        p.m(x - 19, 116); p.l(x - 19 + (x - 180) * 0.08, 137)
                        p.m(x + 28, 137); p.l(x + 28 + (x - 180) * 0.04, 148)
                    }
                }
                b.fill(
                    b.path {
                        $0.m(36, 31); $0.l(101, 57); $0.l(216, 101); $0.l(292, 148)
                        $0.l(120, 148); $0.l(101, 101); $0.l(30, 72)
                    }, tint(0xfffbdc, 0xaaa9ee), alpha: night ? 0.17 : 0.52)
                b.oval(pt(183, 124.4), 110, 18.5, tint(0xc57555, 0x46344d), 0.42)
                b.oval(pt(183, 122.4), 110, 18.5, tint(0xe78b68, 0xbe7679))
                b.oval(pt(183, 122.4), 105.5, 16.3, tint(0xffdaa2, 0xe9af98))
                b.oval(pt(183, 122.4), 101.9, 14.9, tint(0xfaa284, 0xcc8386))
                b.oval(pt(183, 122), 93, 12.8, tint(0xffb597, 0xdc8c8b))
                windowArt(b)
                plant(b)
                shelf(b)
                b.spark(at: pt(125, 38), radius: 4.2, color: tint(0xffb65c, 0xffda97))
                b.spark(at: pt(134, 27), radius: 2.2, color: tint(0xffbd70, 0xffe9af))
                b.spark(at: pt(247, 56), radius: 3.3, color: tint(0xf4ad5a, 0xffe098))
            }
        }
        b.line(window, tint(0xb27447, 0xffdda2), width: 1, alpha: 0.24)
    }

    private func windowArt(_ b: Brush) {
        let arch = b.path { p in
            p.m(18, 72); p.l(18, 37)
            p.c(18, -4, 88, -4, 88, 37)
            p.l(88, 72); p.closeSubpath()
        }
        let frame = tint(0xfff8e0, 0x9c809d)
        b.line(arch, tint(0xeeb482, 0x302e53), width: 9.5)
        b.line(arch, frame, width: 7)
        b.fill(arch, tint(0x9bd5e1, 0x242550))
        b.clip(arch) {
            let disk = tint(0xffd35e, 0xffdda8)
            b.oval(pt(68, 29), 10.8, 10.8, disk)
            if night {
                b.oval(pt(72.4, 25.4), 9.6, 9.6, 0x242550)
                b.spark(at: pt(40, 25), radius: 2.6, color: 0xfff3c5)
                b.spark(at: pt(28, 36), radius: 1.9, color: 0xfff3c5)
                b.spark(at: pt(81, 41), radius: 1.2, color: 0xfff3c5)
            } else {
                for p in [pt(22, 35), pt(32, 32), pt(42, 36), pt(49, 39)] {
                    b.oval(p, 9.2, 7.6, 0xfffcef)
                }
                b.rect(17, 37, 40, 5, 0xfffcef)
            }
            b.fill(
                b.path {
                    $0.m(15, 55); $0.q(42, 38, 65, 59); $0.q(82, 44, 94, 48)
                    $0.l(95, 74); $0.l(14, 75)
                }, tint(0x8ac2ac, 0x565384))
            b.fill(
                b.path {
                    $0.m(14, 65); $0.q(29, 52, 47, 64); $0.q(74, 50, 94, 66)
                    $0.l(99, 75); $0.l(13, 75)
                }, tint(0x659e8c, 0x3d3b69))
            b.stroke(frame, 3.3) {
                $0.m(52, 2); $0.l(52, 75); $0.m(11, 44); $0.l(93, 44)
            }
        }
        b.rect(10, 70, 86, 7.6, tint(0xeaab7c, 0x8c6676), radius: 3)
        b.rect(10, 69.4, 86, 4, tint(0xfff6dd, 0xd8a597), radius: 2)
    }

    private func plant(_ b: Brush) {
        let leaf = tint(0x589775, 0x609687)
        let stem = tint(0x407963, 0x517380)
        b.shadow(at: pt(34, 116), width: 26, height: 5, strength: 0.9)
        for (i, p) in [pt(14, 61), pt(34, 54), pt(61, 70), pt(8, 80), pt(52, 83)].enumerated() {
            let a = pt(33, 96)
            let axis = p - a
            let length = axis.length
            b.group(a, angle: axis.angle + .pi / 2) {
                b.stroke(stem, 1.9) {
                    $0.m(0, 0); $0.q(1, -8, 0, -length)
                }
                let v = i % 2 == 0 ? leaf : stem
                b.fill(
                    b.path {
                        $0.m(0, -length)
                        $0.c(11, -length + 8, 7, -11, 0, -10)
                        $0.c(-8, -13, -7, -length + 4, 0, -length)
                    }, v)
                b.stroke(0xc4d788, 0.85, 0.7) {
                    $0.m(0, -10); $0.l(0, -length + 5.6)
                }
            }
        }
        b.fill(
            b.path {
                $0.m(17, 92); $0.l(50, 92); $0.l(47, 111)
                $0.q(46, 117, 41, 117); $0.l(26, 117); $0.q(21, 117, 20, 112)
            }, tint(0xc46648, 0xb66062))
        b.rect(15.8, 89, 35.7, 7.5, tint(0xf28d60, 0xdd786c), radius: 3)
        b.stroke(0xffdc9c, 1.6, 0.83) {
            $0.m(21, 104); $0.q(32, 111, 46, 104)
        }
    }

    private func shelf(_ b: Brush) {
        b.shadow(at: pt(321, 113), width: 43, height: 6, strength: 0.92)
        for (i, color) in [tint(0x497d84, 0x43717e), tint(0xc86848, 0xb65764), tint(0xe8a144, 0xd7874d)]
            .enumerated()
        {
            b.group(pt(i == 1 ? 295 : 289, 105 - CGFloat(i) * 9.2)) {
                b.rect(0, 0, 58, 9.3, color, radius: 3.5)
                b.rect(6, 1.7, 52, 5.6, tint(0xfff2d5, 0xdbb99e), radius: 2)
            }
        }
        b.group(pt(316, 78)) {
            b.stroke(tint(0x6c9881, 0x619181), 1.8) {
                $0.m(0, 0); $0.q(-1, -19, -13, -29)
                $0.m(0, 0); $0.q(-1, -27, 9, -38)
                $0.m(1, -1); $0.q(6, -19, 19, -24)
            }
            for (i, p) in [pt(-13, -29), pt(9, -38), pt(19, -24)].enumerated() {
                for n in 0..<6 {
                    let a = CGFloat(n) * turn / 6
                    b.oval(p + pt(cosine(a), wave(a)) * 4.7, 3.55, 3.55, i == 1 ? 0xff8b6a : 0xfff8e2)
                }
                b.oval(p, 3.2, 3.2, 0xfab03a)
            }
            b.rect(-6, -12, 12, 12, tint(0x6b9ab1, 0x7795b4), radius: 2)
            b.oval(pt(0, 0), 11.4, 9.5, tint(0x6b9ab1, 0x7795b4))
            b.oval(pt(-5, -3), 2, 3.5, 0xffffee, 0.55)
        }
    }
}
