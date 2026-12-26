import AppKit

struct YarnArt {
    let yarn: Yarn

    func draw(_ b: Brush, at p: CGPoint, radius: CGFloat, angle: CGFloat = 0, thread: Bool = true) {
        let mid = yarn.tint
        let edge = mid.tinted(0x211323, 0.45)
        let threadColor = mid.tinted(0xfff7ef, yarn == .charcoal ? 0.39 : 0.54)
        let s = radius / 10
        b.group(p, x: s, y: s) {
            if thread {
                let curl = b.path { path in
                    path.m(-4, 7)
                    path.c(-12, 13, -17, 7, -13, 5)
                    path.c(-10, 4, -11, 11, -18, 10)
                }
                b.line(curl, 0xffffff, width: 3.6, alpha: 0.9)
                b.line(curl, edge, width: 1.47)
            }
            b.oval(.zero, 11.8, 11.8, 0xffffff, 0.97)
            b.oval(.zero, 10.1, 10.1, edge)
            b.oval(.zero, 9.15, 9.15, mid)
            let disk = CGPath(ellipseIn: CGRect(x: -9, y: -9, width: 18, height: 18), transform: nil)
            b.clip(disk) {
                b.oval(pt(-2.4, -3.3), 8.1, 8.3, 0xffffff, yarn == .charcoal ? 0.04 : 0.12)
                b.group(angle: angle) {
                    b.stroke(threadColor, 1.55, 0.96) {
                        $0.m(-10, 2); $0.q(-2, -7, 8, -5)
                        $0.m(-10, 6); $0.q(-1, -4, 10, -2)
                        $0.m(-8, 9); $0.q(-1, 0, 10, 1.4)
                    }
                    let arc = b.path {
                        $0.m(-8, -7); $0.q(3, -3, 2, 11)
                        $0.m(-12, -4); $0.q(-2, -2, -1.2, 11)
                    }
                    b.line(arc, mid, width: 3.15)
                    b.line(arc, threadColor, width: 1.44, alpha: 0.96)
                }
            }
        }
    }
}
