import AppKit

// Sample the same playground and vector rig used by the settings panel.
// The supplementary captions below the stage belong to the README only.
@main enum Showcase {
    struct Scene {
        let demo: Demo
        let title: String
        let frames: Int
        let coat: Coat
        let yarn: Yarn
        let night: Bool

        init(_ demo: Demo, _ title: String, _ frames: Int, _ coat: Coat, _ yarn: Yarn, _ night: Bool = false) {
            self.demo = demo
            self.title = title
            self.frames = frames
            self.coat = coat
            self.yarn = yarn
            self.night = night
        }
    }

    static let scenes = [
        Scene(.chase, "移动鼠标，追毛球", 64, .ink, .berry),
        Scene(.swat, "右键拍球", 42, .marmalade, .sky),
        Scene(.roll, "滚动翻跟头", 48, .blue, .honey),
        Scene(.hearts, "左右晃动，转圈撒娇", 49, .calico, .lilac),
        Scene(.meow, "中键弹出喵喵气泡", 33, .tuxedo, .mint, true),
        Scene(.chase, "按住左键，扑住毛球", 42, .seal, .tangerine, true),
        Scene(.sleep, "安静一会儿，趴下来睡觉", 76, .snow, .charcoal, true),
    ]

    static func main() {
        let out = CommandLine.arguments[1]
        var n = 0
        for (index, scene) in scenes.enumerated() {
            for frame in 0..<scene.frames {
                autoreleasepool {
                    let t = CGFloat(frame) / 24
                    let style = Appearance(coat: scene.coat, yarn: scene.yarn, size: .big)
                    Canvas.png(String(format: "%@/%04d.png", out, n), width: 384, height: 194, scale: 2) { b in
                        let bg = scene.night ? 0x262431 : 0xfff9f1
                        b.rect(0, 0, 384, 194, bg)
                        b.group(pt(12, 12)) {
                            Room(night: scene.night).draw(b, size: CGSize(width: 360, height: 148))
                            var demo = Playground.demo(scene.demo, time: t, size: style.size)
                            if scene.coat == .seal {
                                let p = smooth(0.08, 0.46, t)
                                demo.cat = pt(153 + 21 * p, 109 + 7 * p)
                                demo.yarn = demo.cat + pt(59 - 16 * p, 14 + wave(.pi * t) * 4)
                                demo.pose = Pose(
                                    clock: t, angle: 0.45, stride: t * turn * 2.1, running: 1 - p * 0.85, down: p)
                                demo.pose.ball = (demo.yarn - demo.cat) * (1 / demo.scale)
                            }
                            demo.draw(b, appearance: style)
                        }
                        b.text(
                            scene.title, at: pt(192, 176.2), size: 12, color: scene.night ? 0xffedd9 : 0x684638,
                            weight: .semibold)
                        for i in 0..<scenes.count {
                            b.oval(
                                pt(22 + CGFloat(i) * 8, 176.2), 2.1, 2.1,
                                index == i ? 0xf87850 : (scene.night ? 0x594957 : 0xebd6c3))
                        }
                        b.text(
                            "YarnCat", at: pt(343, 176.5), size: 11, color: scene.night ? 0xcfaeac : 0x9d6147,
                            weight: .heavy)
                    }
                    n += 1
                }
            }
        }
    }
}
