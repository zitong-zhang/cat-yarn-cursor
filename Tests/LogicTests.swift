import AppKit

// Reproducible without moving the system cursor, enabling a login item or
// touching the app's preferences. Test the simulation with a synthetic clock.
@main enum LogicTests {
    static let screen = CGRect(x: 0, y: -982, width: 1512, height: 982)
    static let p = pt(720, -430)
    static var count = 0

    static func expect(_ ok: @autoclosure () -> Bool, _ name: String, line: UInt = #line) {
        guard ok() else { print("Failed at line \(line) — \(name)"); exit(1) }
        count += 1
    }

    static func main() {
        chasing()
        actions()
        resting()
        teasing()
        boundaries()
        persistence()
        poses()
        print("Passed \(count) motion, geometry, rendering and preference checks.")
    }

    static func chasing() {
        var m = Motion(pointer: p, screen: screen)
        let start = m.cat
        for frame in 1...120 {
            let t = CGFloat(frame) / 60
            let pointer = p + pt(t * 260, 40 * wave(t * 3))
            m.step(to: pointer, screen: screen, now: t)
            expect(m.ball == pointer, "never interpolate the cursor")
            expect((m.ball - m.cat).length < 120, "normal chase remains close")
            expect(m.pose.angle.isFinite && m.pose.ball.x.isFinite, "finite angle")
        }
        expect(m.cat.x - start.x > 400, "cat follows")
        expect(m.pose.running > 0.7 && m.rate == 60, "fast tracking")
        expect(abs(m.yarnRotation) > 0.1, "yarn rotates")
        let target = m.ball
        for i in 1...60 { m.step(to: target, screen: screen, now: 2 + CGFloat(i) / 60) }
        expect((m.cat - m.ball).length < 53, "settles by the ball")
        expect(m.pose.label == "watch", "settled")
        let old = m.cat
        m.step(to: target + pt(99, 0), screen: screen, now: 3.01)
        expect(m.cat.x > old.x && m.cat.x < old.x + 80, "cat has inertia")
    }

    static func actions() {
        var m = Motion(pointer: p, screen: screen)
        m.receive(.rightDown, at: 0)
        m.step(to: p, screen: screen, now: 0.116)
        expect(m.pose.trick == .swat && Skeleton(m.pose).batUp > 0.95, "right paw up")
        m.step(to: p, screen: screen, now: 0.25)
        let s = Skeleton(m.pose)
        expect(s.batDown > 0.96 && s.tap > 0.7, "paw strikes")
        let paw = s.leg(fore: true, side: s.yaw >= 0 ? 1 : -1).d
        expect((paw - s.target).length < 10, "paw lands close to yarn")
        m.step(to: p, screen: screen, now: 0.7)
        expect(m.pose.trick == nil, "swat ends")
        m.receive(.leftDown, at: 1)
        m.step(to: p, screen: screen, now: 1.15)
        expect(m.pose.trick == .pounce && m.pose.down > 0.84, "left pounce")
        m.step(to: p, screen: screen, now: 3)
        expect(m.pose.label == "grab", "hold while dragging")
        m.releaseLostButton(at: 3.1)
        m.step(to: p, screen: screen, now: 3.4)
        m.step(to: p, screen: screen, now: 3.5)
        expect(m.pose.down < 0.05, "lost up cannot leave the cat stuck")
        m.receive(.wheel(-1), at: 4)
        m.step(to: p, screen: screen, now: 4.3)
        expect(m.pose.trick == .roll && Skeleton(m.pose).rotation < -2.7, "roll back")
        for i in 1...80 { m.receive(.wheel(1), at: 4.33 + CGFloat(i) * 0.002) }
        m.step(to: p, screen: screen, now: 4.66)
        expect(m.pose.trick == .roll && m.pose.turnSign == 1, "one queued roll forward")
        m.step(to: p, screen: screen, now: 5.35)
        expect(m.pose.trick == nil, "momentum does not cause an endless backlog")
        m.receive(.middleDown, at: 6)
        m.step(to: p, screen: screen, now: 6.55)
        expect(m.pose.trick == .meow && Skeleton(m.pose).expression.meow == 1, "meow")
        m.receive(.rightDown, at: 6.6)
        expect(m.pose.trick == .swat, "input takes precedence")
        m.reduced = true
        m.receive(.wheel(1), at: 7)
        m.step(to: p, screen: screen, now: 7.25)
        expect(Skeleton(m.pose).rotation == 0, "reduced motion avoids flips")
        m.playful = false
        m.step(to: p, screen: screen, now: 8)
        m.receive(.middleDown, at: 8.1)
        expect(m.pose.trick == nil, "quiet mode")
    }

    static func resting() {
        var m = Motion(pointer: p, screen: screen)
        var states = [String]()
        for frame in 0...360 {
            m.step(to: p, screen: screen, now: CGFloat(frame) / 60)
            if states.last != m.pose.label { states.append(m.pose.label) }
        }
        expect(states == ["watch", "sit", "lie", "sleep"], "watch, sit, lie, sleep")
        expect(m.rate <= 5, "sleep is economical")
        m.step(to: p + pt(24, 0), screen: screen, now: 6.17)
        m.step(to: p + pt(25, 0), screen: screen, now: 6.27)
        expect(m.pose.wake > 0.7 && m.pose.lie < 0.05, "wake at the next movement")
    }

    static func teasing() {
        for enabled in [false, true] {
            var m = Motion(pointer: p, screen: screen)
            m.playful = enabled
            for i in 0...9 {
                let target = p + pt(i % 2 == 0 ? 57 : -57, 0)
                for j in 0..<8 {
                    m.step(to: target, screen: screen, now: CGFloat(i) * 0.135 + CGFloat(j) / 60)
                }
                if i == 4 { expect(m.pose.trick == (enabled ? .hearts : nil), "hearts for short shake") }
            }
            expect(m.pose.trick == (enabled ? .dizzy : nil), "dizzy after more shaking")
        }
        var normal = Motion(pointer: p, screen: screen)
        for i in 0...360 {
            normal.step(
                to: p + pt(i % 2 == 0 ? -4 : 4, 32 * wave(CGFloat(i) * 0.4)),
                screen: screen, now: CGFloat(i) / 60)
            expect(normal.pose.trick == nil, "tiny horizontal movement ignored")
        }
    }

    static func boundaries() {
        let screens = [
            screen, CGRect(x: -1920, y: -1200, width: 1920, height: 1080),
            CGRect(x: 212, y: 0, width: 1024, height: 768),
        ]
        for size in PetSize.allCases {
            var m = Motion(pointer: p, screen: screen, scale: size.scale)
            for (i, bounds) in screens.enumerated() {
                for (j, point) in [
                    pt(bounds.minX, bounds.minY), pt(bounds.maxX, bounds.minY),
                    pt(bounds.minX, bounds.maxY), pt(bounds.maxX, bounds.maxY),
                ].enumerated() {
                    m.step(to: point, screen: bounds, now: CGFloat(i * 4 + j) * 3)
                    expect(m.ball == point, "exact edge")
                    expect(m.cat == m.cat.limited(to: m.safeArea(bounds)), "cat on active monitor")
                    expect(m.pose.ball.length.isFinite && m.pose.ball.length < 200, "bounded travel")
                }
                expect(bounds.flippedY.flippedY == bounds, "coordinate conversion is reversible")
            }
        }
    }

    static func persistence() {
        let suite = "YarnCat.Tests." + UUID().uuidString
        let store = UserDefaults(suiteName: suite)!
        defer { store.removePersistentDomain(forName: suite) }
        expect(Appearance.read(from: store) == Appearance(), "new preferences")
        for coat in Coat.allCases {
            for yarn in Yarn.allCases {
                for size in PetSize.allCases {
                    let v = Appearance(
                        coat: coat, yarn: yarn, size: size, visible: size != .mini, playful: coat != .ink)
                    v.save(to: store)
                    expect(Appearance.read(from: store) == v, "settings round-trip")
                }
            }
        }
        store.set(Data([0, 0, 0]), forKey: Appearance.defaultsKey)
        expect(Appearance.read(from: store) == Appearance(), "damaged preferences fail soft")
    }

    static func poses() {
        let context = CGContext(
            data: nil, width: 200, height: 180, bitsPerComponent: 8, bytesPerRow: 0,
            space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        let b = Brush(context)
        for coat in Coat.allCases {
            for trick in Trick.allCases {
                for frame in 0...24 {
                    let t = CGFloat(frame) / 24
                    var pose = Pose(clock: t * 2, angle: turn * t, stride: t * turn, running: 1)
                    pose.trick = trick
                    pose.progress = t
                    let rig = Skeleton(pose)
                    expect(rig.head.length < 90 && rig.tail.d.length < 100, "bounded rig")
                    expect(rig.rotation.isFinite && rig.headTilt.isFinite, "finite pose")
                    CatArt(coat: coat).draw(b, pose: pose, at: pt(100, 70), scale: 1)
                }
            }
        }
        for yarn in Yarn.allCases { YarnArt(yarn: yarn).draw(b, at: pt(55, 55), radius: 9) }
        expect(context.makeImage() != nil, "all renderers draw")
    }
}
