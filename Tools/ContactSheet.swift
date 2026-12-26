import AppKit

@main
enum Sheet {
    static func main() {
        let out = CommandLine.arguments[1]
        Canvas.png(out + "/coats.png", width: 945, height: 760) { b in
            for (i, coat) in Coat.allCases.enumerated() {
                for row in 0..<7 {
                    b.group(pt(CGFloat(i) * 135, CGFloat(row) * 109)) {
                        b.rect(0, 0, 135, 109, row == 6 ? 0x39324c : ((i + row) % 2 == 0 ? 0xfffdf7 : 0xf7f3ed))
                        let yaw: [CGFloat] = [0.56, 1.58, .pi, -.pi / 2, 2.54, 2.59, 2.86]
                        var p = Pose(clock: 2.1, angle: yaw[row])
                        let origin = pt(67.5, 86)
                        if row == 4 { p.sit = 1 }
                        if row == 5 { p.sit = 1; p.lie = 1; p.doze = 1 }
                        if row == 6 {
                            p.running = 1; p.stride = CGFloat(i) * 0.95
                            YarnArt(yarn: Yarn.allCases[i]).draw(b, at: pt(20, 94), radius: 7.8)
                        }
                        CatArt(coat: coat).draw(b, pose: p, at: origin, scale: 1.08)
                    }
                }
            }
        }
        Canvas.png(out + "/tricks.png", width: 944, height: 816) { b in
            b.rect(0, 0, 944, 816, 0xfffdf8)
            for (row, trick) in Trick.allCases.enumerated() {
                for i in 0..<8 {
                    let t = (CGFloat(i) + 0.5) / 8
                    b.group(pt(CGFloat(i) * 118 + 54, CGFloat(row) * 136 + 106)) {
                        var p = Pose(clock: t * trick.duration, angle: 0.52)
                        p.trick = trick; p.progress = t; p.ball = pt(34, 9)
                        CatArt(coat: row % 2 == 0 ? .ink : .marmalade).draw(b, pose: p, at: .zero, scale: 1)
                        YarnArt(yarn: .berry).draw(b, at: p.ball, radius: 7)
                    }
                }
            }
        }
    }
}
