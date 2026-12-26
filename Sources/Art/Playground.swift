import Foundation

enum Demo: String, CaseIterable {
    case chase = "追逐"
    case swat = "拍球"
    case roll = "翻滚"
    case hearts = "撒娇"
    case meow = "喵喵"
    case sleep = "打盹"

    var help: String {
        switch self {
        case .chase: return "移动鼠标追球，按住左键扑住它"
        case .swat: return "右键或按住 Control 点按"
        case .roll: return "滚动滚轮，或在触控板上双指滑动"
        case .hearts: return "左右晃动几次，继续晃还有彩蛋"
        case .meow: return "按下鼠标中键，冒出无声气泡"
        case .sleep: return "静止约 2 秒坐下，约 4 秒入睡"
        }
    }

    var trick: Trick? {
        switch self {
        case .chase, .sleep: return nil
        case .roll: return .roll
        case .hearts: return .hearts
        case .swat: return .swat
        case .meow: return .meow
        }
    }
}

struct Playground {
    var cat: CGPoint
    var yarn: CGPoint
    var scale: CGFloat
    var angle: CGFloat
    var pose: Pose

    static func scale(for size: PetSize) -> CGFloat { 0.64 + size.scale * 0.47 }

    // The demo stage uses the same renderers and poses as the live desktop.
    static func demo(_ mode: Demo, time t: CGFloat, size: PetSize, reduced: Bool = false) -> Self {
        var p = Pose(clock: t, angle: 0.66, stride: t * turn * 2.45)
        p.reduced = reduced
        let scale = min(scale(for: size), mode == .meow ? 1.25 : 1.55)
        p.blink = envelope(t.truncatingRemainder(dividingBy: 3.2), 1.01, 1.09, 1.16, 1.21)
        var cat = pt(159, 114)
        var ball = pt(206, 124)
        var rotation: CGFloat = 0
        switch mode {
        case .chase:
            let a = reduced ? CGFloat(0.35) : t * 1.83 + 0.05
            cat.x = 180 + 53 * wave(a)
            cat.y = 113 + 3 * wave(a * 2)
            p.running = reduced ? 0 : 0.45 + 0.55 * abs(cosine(a))
            p.angle = atan2(0.56 + wave(2 * a) * 0.13, cosine(a))
            ball = pt(cat.x + 48 * cosine(a) * scale, cat.y + 9 + wave(a * 3) * 6)
            rotation = 6 * wave(a)
        case .sleep:
            let u = t.truncatingRemainder(dividingBy: 7)
            p.sit = smooth(0.12, 0.54, u) * (1 - smooth(6.69, 7, u))
            p.lie = smooth(0.86, 1.53, u) * (1 - smooth(6.65, 6.97, u))
            p.doze = smooth(1.44, 1.84, u) * (1 - smooth(6.48, 6.84, u))
        default:
            if let trick = mode.trick {
                let gap: CGFloat = mode == .swat ? 0.65 : 0.48
                let period = gap + trick.duration
                let elapsed = t.truncatingRemainder(dividingBy: period)
                if elapsed < trick.duration {
                    p.trick = trick
                    p.progress = elapsed / trick.duration
                    p.turnSign = Int(t / period) % 2 == 0 ? 1 : -1
                }
                if mode == .swat { ball = cat + pt(35, 9) * scale }
                if mode == .meow { cat.y = 119 }
            }
        }
        p.ball = (ball - cat) * (1 / scale)
        return Self(cat: cat, yarn: ball, scale: scale, angle: rotation, pose: p)
    }

    func draw(_ b: Brush, appearance: Appearance, showBall: Bool = true) {
        CatArt(coat: appearance.coat).draw(b, pose: pose, at: cat, scale: scale, halo: false)
        if showBall {
            YarnArt(yarn: appearance.yarn).draw(b, at: yarn, radius: 8.45 * scale, angle: angle)
        }
    }
}
