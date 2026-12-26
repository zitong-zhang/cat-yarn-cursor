import AppKit

@main enum Installer {
    static func main() {
        for scale in 1...2 {
            let suffix = scale == 1 ? "" : "@2x"
            Canvas.png(".build/Install\(suffix).png", width: 600, height: 360, scale: CGFloat(scale)) { b in
                b.rect(0, 0, 600, 360, 0xfff5e3)
                b.oval(pt(300, 428), 570, 151, 0xfddbb3)
                b.oval(pt(300, 434), 492, 141, 0xffe8c4)
                b.text("毛球与猫", at: pt(300, 43), size: 24, color: 0x31212b, weight: .heavy)
                b.text("把 YarnCat 拖进右侧的「应用程序」", at: pt(300, 78), size: 14.5, color: 0x76534b, weight: .medium)
                b.spark(at: pt(224, 45), radius: 7, color: 0xffb442)
                b.spark(at: pt(379, 41), radius: 5, color: 0xffac4b)
                b.spark(at: pt(387, 33), radius: 2.7, color: 0xf68446)
                b.stroke(0xe8724e, 4.15) {
                    $0.m(239, 166); $0.c(271, 122, 310, 207, 357, 161)
                    $0.m(338, 161); $0.q(350, 163, 359, 158); $0.q(357, 166, 358, 179)
                }
                b.oval(pt(229, 175), 2.4, 2.4, 0xe8724e)
                b.oval(pt(219, 181), 1.8, 1.8, 0xe8724e)
                b.oval(pt(208, 184), 1.35, 1.35, 0xe8724e)
                var p = Pose(clock: 0.15, angle: 0.44, stride: 1.1, running: 0.84, down: 0.44)
                p.ball = pt(52, 6)
                CatArt(coat: .ink).draw(b, pose: p, at: pt(246, 316), scale: 1.06, halo: false)
                b.stroke(0xde5060, 2.3) {
                    $0.m(306, 329); $0.c(332, 332, 355, 310, 343, 307)
                    $0.c(326, 301, 343, 343, 398, 315)
                    $0.q(421, 304, 444, 319)
                }
                YarnArt(yarn: .berry).draw(b, at: pt(306, 319), radius: 12.7, angle: 0.55, thread: false)
                b.spark(at: pt(299, 296), radius: 4.8, color: 0xf3943c)
                b.spark(at: pt(311, 289), radius: 3, color: 0xf9ad4f)
            }
        }
    }
}
