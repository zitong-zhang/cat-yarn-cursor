import Foundation

// Project a four-legged rig onto a slightly overhead view. The spine stays
// horizontal in profile, while the hips recede behind the head on a turn.
struct Skeleton {
    var hip: CGPoint
    var shoulder: CGPoint
    var head: CGPoint
    var expression: Expression
    var yaw: CGFloat
    var depth: CGFloat
    var headTilt: CGFloat
    var run: CGFloat
    var crouch: CGFloat
    var sit: CGFloat
    var lie: CGFloat
    var phase: CGFloat
    var clock: CGFloat
    var lift: CGFloat
    var rotation: CGFloat
    var curl: CGFloat
    var flop: CGFloat
    var batUp: CGFloat
    var batDown: CGFloat
    var happy: CGFloat
    var tap: CGFloat
    var sign: CGFloat
    var tailSwing: CGFloat
    var target: CGPoint

    init(_ p: Pose) {
        let progress = p.progress
        let energy: CGFloat = p.reduced ? 0.2 : 1
        let swat = p.trick == .swat
        let pounce = p.trick == .pounce
        let roll = p.trick == .roll
        let dizzy = p.trick == .dizzy
        let meow = p.trick == .meow ? envelope(progress, 0, 0.11, 0.8, 0.97) : 0
        happy = p.trick == .hearts ? envelope(progress, 0, 0.13, 0.84, 1) : 0
        curl = roll ? envelope(progress, 0.03, 0.24, 0.70, 0.95) * energy : 0
        flop = dizzy ? envelope(progress, 0.33, 0.47, 0.80, 0.97) : 0
        let spinning = dizzy ? envelope(progress, 0.01, 0.06, 0.31, 0.42) : 0
        batUp = swat ? envelope(progress, 0, 0.22, 0.30, 0.50) : 0
        batDown = swat || pounce ? envelope(progress, swat ? 0.29 : 0, swat ? 0.5 : 0.28, 0.66, 1) : 0
        tap = swat || pounce ? envelope(progress, swat ? 0.43 : 0.21, swat ? 0.51 : 0.3, 0.58, 0.87) : 0
        sign = cosine(p.angle) >= 0 ? 1 : -1
        let direction = p.turnSign
        var angle = p.angle
        if !p.reduced {
            if p.trick == .hearts { angle += turn * smooth(0.06, 0.88, progress) * direction }
            if dizzy { angle += turn * 1.98 * smooth(0, 0.36, progress) * direction }
        }
        clock = p.clock
        phase = p.stride
        sit = p.sit
        lie = p.lie
        let side = mix(cosine(angle), sign * 0.71, sit)
        let forward = mix(wave(angle), 0.704, sit)
        yaw = mix(mix(side, sign * 0.88, curl), sign, max(flop, lie))
        depth = mix(forward, 0.19, max(curl, flop, lie))
        run = p.running * (1 - max(sit, happy, curl, flop)) * energy
        crouch = max(p.down, batDown) * (1 - sit)
        let breath = wave(clock * (turn * 0.46)) * (p.reduced ? 0.33 : 0.78)
        let bounce = max(0, wave(phase - 0.63)) * 5.2 * run
        let spring = abs(wave(3.7 * .pi * progress)) * happy * 7
        let arc = roll ? wave(.pi * progress) * 8.5 : 0
        lift = bounce + (spring + arc + spinning * 2.8 + p.wake * 7.7 + batUp * 1.5) * energy
        rotation = 0
        if roll && !p.reduced { rotation = turn * smooth(0.12, 0.84, progress) * direction }
        if dizzy { rotation = sign * .pi * flop * energy }
        let extensionX = run * cosine(phase) * 2.7 + crouch * 2.6
        let reach = 10.2 + extensionX
        let stretch = 8.3 + extensionX * 0.48
        let hipY = -17.5 - depth * stretch - crouch * 2.1 - run * 1.25 * cosine(phase)
        let shoulderY = -18.75 + depth * stretch + crouch * 6.6 - batUp * 5.3
        hip = pt(-yaw * reach, hipY + breath * 0.49)
        shoulder = pt(yaw * reach, shoulderY + breath)
        hip = hip.lerp(pt(-sign * 4.9, -13.0), sit).lerp(pt(-sign * 6.1, -12.3 + breath), lie)
        shoulder = shoulder.lerp(pt(sign * 5.7, -22 + breath), sit).lerp(pt(sign * 6.6, -10.8 + breath), lie)
        hip = hip.lerp(pt(-sign * 4, -22), curl).lerp(pt(-sign * 10, -23), flop)
        shoulder = shoulder.lerp(pt(sign * 3, -19), curl).lerp(pt(sign * 8.2, -21), flop)
        let neck = pt(yaw * (6.6 + 2 * crouch), -16.6 + 3 * crouch - 1.9 * meow - 0.7 * run * cosine(phase))
        head = shoulder + neck
        head = head.lerp(pt(sign * 6.3, -40.7 + breath), sit)
        head = head.lerp(pt(sign * 9.6, -12.7 + breath * 0.61), lie)
        head = head.lerp(pt(sign * 6.5, -15), curl).lerp(pt(sign * 18.3, -28.6), flop)
        headTilt = yaw * (0.063 + 0.15 * crouch - 0.21 * batUp - 0.29 * meow)
        headTilt += (wave(clock * 4.6) * 0.043 * (1 - p.doze) + run * 0.062 * wave(phase)) * energy
        headTilt = mix(headTilt, -sign * 0.11, lie)
        headTilt = mix(headTilt, sign * 0.98, curl)
        headTilt = mix(headTilt, -sign * 1.37, flop)
        let look = pt(yaw, depth).lerp(pt(sign * 0.27, 0.96), max(sit, flop))
        let face = look.lerp(pt(sign * 0.31, 0.91), meow)
        expression = Expression(
            facing: face, blink: max(max(p.blink, p.doze), curl),
            smile: max(happy, meow), meow: meow, dizzy: max(spinning, flop),
            ears: energy * (wave(clock * 4) * 0.72 + wave(phase) * run * 1.1),
            gaze: 0.53 + 0.28 * crouch - happy - 0.67 * meow)
        tailSwing = energy * (wave(clock * 4.15) * (5.6 + run * 4) + wave(phase) * run * 4.5)
        target = p.ball + pt(0, lift)
    }

    var tail: Cubic {
        let base = hip + pt(-yaw * 8.6, -4.2 - depth * 3)
        let sway = tailSwing + depth * 7
        let moving = pt(-yaw * 14 * run, 8 * run)
        var a = base
        var b = base + pt(-yaw * 5 + sway * 0.27, -10) + moving * 0.7
        var c = base + pt(-yaw * 10 + sway * 0.8, -26) + moving
        var d = base + pt(-yaw * 4 + sway, -39 + 3 * wave(clock * 2)) + moving
        a = a.lerp(hip + pt(-sign * 8, 5), sit)
        b = b.lerp(pt(-sign * 19, -1), sit)
        c = c.lerp(pt(-sign * 34, -3), sit)
        d = d.lerp(pt(-sign * 40, -5 + tailSwing * 0.52), sit)
        a = a.lerp(hip + pt(-sign * 9.5, -2.2), lie)
        b = b.lerp(pt(-sign * 33, -1), lie)
        c = c.lerp(pt(-sign * 6, 1.6), lie)
        d = d.lerp(pt(sign * 7, -1.6), lie)
        a = a.lerp(pt(-sign * 10, -23), curl)
        b = b.lerp(pt(-sign * 20, -5), curl)
        c = c.lerp(pt(sign * 2, -2), curl)
        d = d.lerp(pt(sign * 12, -10), curl)
        b = b.lerp(a + pt(-yaw * 10, 0), flop)
        c = c.lerp(a + pt(-yaw * 19, -1), flop)
        d = d.lerp(a + pt(-yaw * 25, 0 + tailSwing * 0.4), flop)
        return Cubic(a, b, c, d)
    }

    func leg(fore: Bool, side: CGFloat) -> Cubic {
        let joint = fore ? shoulder : hip
        let lateral = pt(-depth * side * 5.7, yaw * side * 2.6)
        let phaseOffset: CGFloat = fore ? 0 : .pi * 0.93
        let step = phase + phaseOffset + side * 0.76
        let stride = wave(step) * run
        let high = max(0, cosine(step)) * run
        let axis = pt(yaw, depth * 0.72)
        var start = joint + lateral * 0.69 + pt(0, 2)
        let ground = (fore ? 1.0 : -1.0) * depth * 7.8
        var toe = pt(joint.x, -4.65 + ground) + lateral + axis * (stride * 13.5 + (fore ? 1.0 : -1.0))
        toe.y -= high * 7.6
        if fore {
            toe = toe.lerp(pt(sign * 8, -4.55) + pt(-side * 4.8, side * 1.1), sit)
            toe = toe.lerp(pt(sign * 14, -4.2) + pt(side * 4, side * 0.4), lie)
            let hit = start + (target - start).capped(30)
            let batting = (yaw >= 0) == (side > 0)
            if batting {
                let up = pt(22 * sign, -12.6)
                toe = toe.lerp(start + up, batUp)
            }
            let reach = batting ? crouch : max(0, crouch - batDown)
            toe = toe.lerp(hit + lateral * 0.55 - axis * 3, reach)
        } else {
            toe = toe.lerp(pt(-sign * 7, -4.3) + pt(side * 4.3, 0), sit)
            toe = toe.lerp(hip + pt(0, 6), lie)
        }
        toe = toe.lerp(pt(0, -12) + lateral, curl)
        toe = toe.lerp(start + pt(side * 3, 19 + side * 3 + 2 * wave(clock * 13 + side)), flop)
        let bend = axis * ((fore ? -1 : 1) * (1.8 + high * 5.0) * (1 - crouch))
        let elbow = start.lerp(toe, 0.52) + bend
        start.y -= sit * (fore ? 1 : 0)
        return Cubic(start, elbow, toe.lerp(elbow, 0.55), toe)
    }
}
