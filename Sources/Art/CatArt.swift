import AppKit

struct CatArt {
    let coat: Coat

    func draw(_ b: Brush, pose: Pose, at feet: CGPoint, scale: CGFloat, halo: Bool = true) {
        let s = Skeleton(pose)
        b.group(feet, x: scale, y: scale) {
            let shadowSize = 24 + abs(s.yaw) * 9 + s.lie * 5 - s.curl * 6
            b.shadow(
                at: pt(1.4, -0.9), width: shadowSize, height: 6.4 + abs(s.depth) * 3,
                strength: clamp(1 - s.lift * 0.061, 0.34, 1))
            b.group(pt(0, -s.lift)) {
                // A thin soft rim keeps dark coats legible on a dark desktop.
                if halo {
                    b.g.saveGState()
                    b.g.setShadow(offset: .zero, blur: scale * 2.6, color: 0xffffff.ink(0.92))
                    b.g.beginTransparencyLayer(auxiliaryInfo: nil)
                }
                b.group(pt(0, -22 + s.curl * 4 + s.flop * 4), angle: s.rotation) {
                    b.group(pt(0, 22)) { body(b, s) }
                }
                if halo {
                    b.g.endTransparencyLayer()
                    b.g.restoreGState()
                }
                accents(b, s, pose)
            }
        }
    }

    private func body(_ b: Brush, _ s: Skeleton) {
        let back = s.depth < -0.25
        let side: CGFloat = s.yaw < 0 ? -1 : 1
        let face = HeadArt(coat: coat)
        let curled = s.curl > 0.55
        if !back { tail(b, s) }
        if back { face.draw(b, at: s.head, tilt: s.headTilt, expression: s.expression) }
        leg(b, s, fore: false, side: -side, far: true)
        leg(b, s, fore: true, side: -side, far: true)
        if back { leg(b, s, fore: true, side: side, far: true) }
        torso(b, s)
        if !back {
            leg(b, s, fore: false, side: side, far: false)
            if !curled && s.batUp < 0.1 { leg(b, s, fore: true, side: side, far: false) }
            face.draw(b, at: s.head, tilt: s.headTilt, expression: s.expression)
            if curled || s.batUp >= 0.1 { leg(b, s, fore: true, side: side, far: false) }
        } else {
            leg(b, s, fore: false, side: side, far: false)
            tail(b, s)
        }
    }

    private func torso(_ b: Brush, _ s: Skeleton) {
        let f = coat.colors
        let sign: CGFloat = s.yaw < 0 ? -1 : 1
        let a = s.hip
        let d = s.shoulder
        let rr: CGFloat = 12.45 + s.sit * 1.6 + s.curl * 2.0
        let rf: CGFloat = 11.45 + s.curl * 2.5
        let mid = (a.x + d.x) / 2
        // The contour follows the projected spine, including end-on views.
        // Using a fixed left/right hull here would cross the outline on turns.
        let spine = Cubic(a, a.lerp(d, 0.33), a.lerp(d, 0.67), d)
        let hull = spine.contour(start: rr, end: rf, count: 3)
        b.fill(hull, f.base)
        b.clip(hull) {
            switch coat {
            case .marmalade, .blue:
                for i in -1...1 {
                    let x = mid + CGFloat(i) * 6.2
                    b.fill(
                        b.path {
                            $0.m(x - 3.5, -40)
                            $0.q(x - 1, a.y + 3, x + 1, a.y - 3)
                            $0.q(x + 3, a.y - 7, x + 3.2, -40)
                        }, f.stripe)
                }
            case .calico:
                b.oval(a + pt(-sign * 6, -4), 9.8, 12.5, f.patch)
                b.oval(a + pt(sign * 5.4, -8.4), 8.4, 9.3, f.stripe)
                b.oval(d + pt(sign * 5, 2), 6.7, 7, f.patch)
            case .tuxedo:
                b.oval(d + pt(sign * 6.3, 3.6), 7.3, 10, f.chin)
            default: break
            }
        }
        if !f.dark { b.line(hull, f.seam, width: 0.72) }
    }

    private func leg(_ b: Brush, _ s: Skeleton, fore: Bool, side: CGFloat, far: Bool) {
        if s.lie > 0.77 && !fore { return }
        let f = coat.colors
        let bone = s.leg(fore: fore, side: side)
        let width: CGFloat = fore ? 4.46 : 4.78
        let shape = bone.contour(start: fore ? 5.84 : 7.86, end: width, count: 7)
        let color = far ? f.shade : f.base
        if far || abs(s.depth) > 0.5 || s.flop > 0.05 || s.batUp > 0.05 {
            b.line(shape, f.seam, width: f.dark ? 1.05 : 1.28, alpha: f.dark ? 0.61 : 1)
        } else if !f.dark {
            b.line(shape, f.seam, width: 1.17)
        }
        b.fill(shape, color)
        if !far && s.batUp < 0.05 && s.flop < 0.05 {
            let root: CGFloat = fore ? 6.55 : 8.55
            b.oval(bone.a, root, root, color)
        }
        if f.toe != f.base {
            b.clip(shape) {
                let tip = far ? f.toe.tinted(0x342936, 0.18) : f.toe
                b.oval(bone.d, width + 2, coat == .seal ? 9 : 4.9, tip)
            }
        }
        if s.batUp > 0.76 && !far && fore {
            b.oval(bone.d, 1.92, 1.53, 0xf78d9f)
            for i: CGFloat in [-1, 0, 1] {
                b.oval(bone.d + pt(i * 1.98, -2.36 + 0.64 * abs(i)), 0.65, 0.79, 0xffb3ac)
            }
        }
    }

    private func tail(_ b: Brush, _ s: Skeleton) {
        let f = coat.colors
        let curve = s.tail
        let shape = curve.contour(start: 4.23, end: 1.51, count: 21)
        b.line(shape, f.seam, width: 1.15, alpha: f.dark ? 0.7 : 1)
        let color = coat == .seal || coat == .calico ? f.stripe : f.base
        b.fill(shape, color)
        guard [.marmalade, .blue, .calico, .tuxedo].contains(coat) else { return }
        b.clip(shape) {
            if coat != .tuxedo {
                let accent = coat == .calico ? f.patch : f.stripe
                for t: CGFloat in [0.34, 0.55, 0.74] {
                    let n = curve.normal(t) * 6
                    let c = curve.position(t)
                    b.stroke(accent, 3.35) {
                        $0.move(to: c - n); $0.addLine(to: c + n)
                    }
                }
            }
            b.oval(curve.d, 6, 6, f.toe)
        }
    }

    private func accents(_ b: Brush, _ s: Skeleton, _ p: Pose) {
        if s.tap > 0 {
            let contact = s.leg(fore: true, side: s.yaw >= 0 ? 1 : -1).d
            b.group(contact, alpha: s.tap) {
                for i: CGFloat in [0.23, 0.82, 1.45, 2.45, 3.54, 5.35] {
                    let v = pt(cosine(i), wave(i))
                    let radius: CGFloat = 7 + (1 - s.tap) * 3.2
                    let path = b.path {
                        $0.move(to: v * radius); $0.addLine(to: v * (radius + 3.4))
                    }
                    b.line(path, 0xffffff, width: 2.8)
                    b.line(path, 0x49323e, width: 1.28)
                }
            }
        }
        if s.curl > 0.08 && !p.reduced {
            for side: CGFloat in [-1, 1] {
                b.group(pt(0, -20), x: side, alpha: s.curl) {
                    b.stroke(0x8e849a, 1.34, 0.75) {
                        $0.m(20, -14); $0.q(27, -6, 24, 5)
                        $0.m(25, -12); $0.q(29, -6, 27, 0)
                    }
                }
            }
        }
        if s.happy > 0 {
            for i in 0..<4 {
                let shift = CGFloat(i) / 4
                let age = (p.progress * 2 + shift).truncatingRemainder(dividingBy: 1)
                let side: CGFloat = i % 2 == 0 ? 1 : -1
                let x = side * (15 + 13 * age) + 2 * wave(age * turn + shift)
                let y = -48 - age * 27
                let a = envelope(age, 0, 0.16, 0.62, 1) * s.happy
                let size = 0.72 + shift * 0.46
                b.group(pt(x, y), angle: side * 0.18, x: size, y: size, alpha: a) {
                    let heart = b.path {
                        $0.m(0, 4); $0.c(-10, -2, -3, -8, 0, -3); $0.c(3, -8, 10, -2, 0, 4)
                    }
                    b.line(heart, 0xfff9ec, width: 1.6)
                    b.fill(heart, i % 3 == 1 ? 0xff7f69 : 0xffb12d)
                }
            }
        }
        if s.flop > 0 {
            for i in 0..<5 {
                let a = CGFloat(i) * turn / 5 + p.clock * 4.4
                b.group(pt(-s.sign * 16 + cosine(a) * 16, -32 + wave(a) * 4), alpha: s.flop) {
                    b.spark(at: .zero, radius: 3.95, color: 0xfffee2)
                    b.spark(at: .zero, radius: 3.1, color: 0xfca922)
                }
            }
        }
        let meow = s.expression.meow
        if meow > 0.01 {
            let bubbleScale = (meow + 0.10 * envelope(p.progress, 0.06, 0.14, 0.15, 0.26))
            b.group(s.head + pt(s.sign * 9, -36), angle: -0.07, x: bubbleScale, y: bubbleScale, alpha: meow) {
                for i: CGFloat in [0, 1] {
                    let q = pt(-s.sign * (7 + i * 3), 10 + i * 3.5)
                    b.oval(q, 2.4 - i * 0.65, 2.3 - i * 0.6, 0x211b26)
                    b.oval(q, 1.52 - i * 0.43, 1.45 - i * 0.35, 0xfffcf4)
                }
                b.oval(.zero, 22.7, 10.4, 0x211b26)
                b.oval(.zero, 21.35, 9.04, 0xfffcf4)
                b.text("MEOW!", at: .zero, size: 10.4, color: 0x292131, weight: .heavy)
            }
        }
        if p.doze > 0.02 {
            for i in 0..<3 {
                let offset = CGFloat(i) / 3
                let t = p.reduced ? offset + 0.16 : (p.clock * 0.46 + offset).truncatingRemainder(dividingBy: 1)
                let alpha = envelope(t, 0, 0.19, 0.70, 1) * p.doze
                let x = -s.sign * (9 + t * 11 + 2 * wave(t * turn))
                b.group(pt(x, -28 - t * 25), angle: 0.18 * wave(t * turn), alpha: alpha) {
                    b.text("Z", at: .zero, size: 6.4 + 6.7 * t, color: 0x494157, weight: .heavy, outline: 5)
                }
            }
        }
    }
}
