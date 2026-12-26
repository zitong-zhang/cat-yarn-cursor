import AppKit

struct Expression {
    var facing = pt(0, 1)
    var blink: CGFloat = 0
    var smile: CGFloat = 0
    var meow: CGFloat = 0
    var dizzy: CGFloat = 0
    var ears: CGFloat = 0
    var gaze: CGFloat = 0.35
}

struct HeadArt {
    let coat: Coat

    private func shape(_ span: CGFloat, _ tilt: CGFloat) -> CGPath {
        let p = CGMutablePath()
        p.m(-15.8, -2)
        p.c(-16, -8, -span - 3, -18 + tilt, -span - 1.4, -21.4 + tilt)
        p.c(-span - 0.5, -23.8 + tilt, -span + 0.6, -23.7 + tilt, -span + 2, -21.9 + tilt)
        p.l(-2.9, -13.1)
        p.q(0, -13.55, 2.9, -13.1)
        p.l(span - 2, -21.9 - tilt)
        p.c(span - 0.6, -23.7 - tilt, span + 0.5, -23.8 - tilt, span + 1.4, -21.4 - tilt)
        p.c(span + 3, -18 - tilt, 16, -8, 15.8, -2)
        p.c(16.1, 7.7, 9.5, 12.55, 0, 12.8)
        p.c(-9.5, 12.55, -16.1, 7.7, -15.8, -2)
        p.closeSubpath()
        return p
    }

    func draw(_ b: Brush, at center: CGPoint, tilt: CGFloat, expression e: Expression, icon: Bool = false) {
        let f = coat.colors
        let yaw = e.facing.x
        let side = abs(yaw)
        let front = e.facing.y
        let profile = side * (1 - smooth(0.20, 0.94, front))
        let span = 10.35 - 4.85 * profile
        let earTilt = e.ears + yaw * (1.65 + profile)
        let faceX = yaw * (8.0 + profile * 3.6)
        let eyesY = 1.7 + e.gaze * 1.7 - e.meow * 1.9
        b.group(center, angle: tilt, x: 1 - 0.17 * profile) {
            let head = shape(span, earTilt)
            b.fill(head, f.base)
            b.clip(head) {
                if coat == .calico {
                    b.oval(pt(-11 + yaw * 3, -11), 14.6, 14.7, f.stripe)
                    b.oval(pt(12 + yaw * 4, -13), 10.6, 17.3, f.patch)
                }
                if coat == .seal {
                    for s: CGFloat in [-1, 1] { b.oval(pt(s * (span + 2), -18), 7, 10.7, f.stripe) }
                }
                guard front > -0.56 else { return }
                let visibility = smooth(-0.56, -0.18, front)
                for s: CGFloat in [-1, 1] {
                    let x = span * s
                    let y = -18.9 - earTilt * s
                    b.fill(
                        b.path {
                            $0.m(x, y)
                            $0.q(x + 2.3 * s, y + 5, x + 2.0 * s, -9.6)
                            $0.q(x, -11.5, x - 3.4 * s, -12)
                            $0.q(x - 1.9 * s, y + 1.7, x, y)
                        }, f.innerEar, alpha: (icon ? 0.95 : 0.7) * visibility)
                }
                b.group(pt(faceX, eyesY), alpha: visibility) {
                    markings(b, f: f, profile: profile, yaw: yaw)
                    let gap = (icon ? 6.15 : 5.95) - smooth(0.18, 1, profile) * 4.0
                    for s: CGFloat in [-1, 1] {
                        let far = s * yaw > 0
                        let width = far ? 1 - smooth(0.17, 0.86, profile) : (1 - profile * 0.17)
                        if width > 0.03 {
                            let offset = s * gap
                            b.group(pt(offset, 0), x: width, y: 1) {
                                eye(b, f: f, e: e, icon: icon)
                            }
                        }
                    }
                    if e.meow > 0.02 {
                        b.group(pt(0, 5.7), x: e.meow, y: e.meow) {
                            b.oval(.zero, 3.8, 4.1, 0x411d30)
                            b.oval(pt(0, 1.8), 2.55, 2.75, 0xff8291)
                            b.stroke(0xf94c6b, 0.65) {
                                $0.m(0, 0.6); $0.l(0, 1.9)
                            }
                        }
                    } else if coat != .ink || icon {
                        b.fill(
                            b.path {
                                $0.m(-1.45, 3.1); $0.q(0, 2.45, 1.45, 3.1)
                                $0.q(1.5, 3.9, 0, 4.55); $0.q(-1.5, 3.9, -1.45, 3.1)
                            }, coat == .seal ? 0x39232b : 0xe78283)
                    }
                }
            }
            b.line(head, f.seam, width: icon ? 0.42 : 0.67, alpha: f.dark ? 0.72 : 0.95)
        }
    }

    private func markings(_ b: Brush, f: Fur, profile: CGFloat, yaw: CGFloat) {
        switch coat {
        case .ink, .snow: break
        case .seal:
            b.oval(pt(0, 0.2), 12, 10.2, f.patch)
            b.oval(pt(0, 1.8), 8, 7.2, f.stripe, 0.46)
        case .marmalade, .blue:
            for i in -1...1 {
                let x = CGFloat(i) * 4
                b.fill(
                    b.path {
                        $0.m(x - 1.95, -17); $0.q(x - 0.8, i == 0 ? -4.0 : -7.0, x + 0.3, i == 0 ? -5.8 : -8.8)
                        $0.q(x + 1.4, -10, x + 1.95, -17)
                    }, f.stripe)
            }
            for s: CGFloat in [-1, 1] {
                b.stroke(f.stripe, 1.65, 0.91) {
                    $0.m(15 * s, 1.5); $0.q(13 * s, 2.4, 11.5 * s, 2.2)
                    $0.m(15 * s, 4.5); $0.q(13 * s, 5.4, 11 * s, 5.1)
                }
            }
            b.oval(pt(0, 8.8), 8.5, 6.9, f.chin)
        case .tuxedo:
            b.fill(
                b.path {
                    $0.m(0, -6)
                    $0.c(0.2, 3.3, 4, 4.4, 8, 5.3)
                    $0.l(10, 13); $0.l(-10, 13); $0.l(-8, 5.3)
                    $0.c(-4, 4.4, -0.2, 3.3, 0, -6)
                }, f.chin)
        case .calico:
            b.oval(pt(-9 - 3 * yaw, -3), 5.4 - profile, 5.1, f.stripe)
        }
    }

    private func eye(_ b: Brush, f: Fur, e: Expression, icon: Bool) {
        if e.dizzy > 0.4 {
            b.stroke(f.lid, 1.28) { p in
                p.m(0, 0)
                for i in 1...25 {
                    let t = CGFloat(i) / 25
                    p.l(cos(t * 10) * t * 3.35, sin(t * 10) * t * 3.35)
                }
            }
            return
        }
        let blink = max(e.blink, e.smile)
        let r: CGFloat = icon ? 4.1 : 3.64
        if blink > 0.79 {
            let y: CGFloat = e.smile > 0.5 ? 1.2 : -0.28
            let bend: CGFloat = e.smile > 0.5 ? -3.3 : 2.6
            b.stroke(f.lid, 1.64) {
                $0.m(-2.91, y); $0.q(0, bend, 2.91, y)
            }
        } else {
            b.group(y: 1 - blink) {
                if !f.dark { b.oval(.zero, r + 0.58, r + 0.79, 0x3a2531) }
                b.oval(.zero, r, r + 0.28, f.iris)
                let pupil = pt(e.facing.x * 0.54, e.gaze * 0.66)
                b.oval(pupil, r * 0.608, r * 0.696, 0x16121a)
                b.oval(pupil + pt(-1, -1.24), icon ? 0.87 : 0.54, icon ? 0.87 : 0.54, 0xfff5dc, 0.88)
            }
        }
    }
}
