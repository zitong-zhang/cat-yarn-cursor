import Foundation

enum Trick: String, CaseIterable {
    case swat, pounce, roll, hearts, dizzy, meow

    var duration: CGFloat {
        switch self {
        case .swat: return 0.46
        case .pounce: return 0.39
        case .roll: return 0.64
        case .hearts: return 1.95
        case .dizzy: return 2.05
        case .meow: return 1.08
        }
    }
}

enum Gesture {
    case leftDown, leftUp, rightDown, middleDown, wheel(CGFloat)
}

// All motion and drawing use a downward Y axis, in points. The renderer never
// smooths the ball. Only the paws travel after it.
struct Pose {
    var clock: CGFloat = 0
    var angle: CGFloat = 0.38
    var stride: CGFloat = 0
    var running: CGFloat = 0
    var down: CGFloat = 0
    var sit: CGFloat = 0
    var lie: CGFloat = 0
    var doze: CGFloat = 0
    var blink: CGFloat = 0
    var wake: CGFloat = 0
    var trick: Trick?
    var progress: CGFloat = 0
    var turnSign: CGFloat = 1
    var ball = pt(43, 10)
    var reduced = false

    var label: String {
        if let trick { return trick.rawValue }
        if doze > 0.2 { return "sleep" }
        if lie > 0.05 { return "lie" }
        if sit > 0.05 { return "sit" }
        if down > 0.1 { return "grab" }
        return running > 0.1 ? "chase" : "watch"
    }
}

struct Motion {
    private(set) var cat: CGPoint
    private(set) var ball: CGPoint
    private(set) var yarnRotation: CGFloat = 0
    private(set) var pose = Pose()
    private var time: CGFloat
    private var lastActivity: CGFloat
    private var lastMove: CGFloat
    private var started: CGFloat = -.infinity
    private var wakeTime: CGFloat = -.infinity
    private var previousTurn: CGFloat = -.infinity
    private var lastFacing: CGFloat = 1
    private var reversals: [CGFloat] = []
    private var direction: CGFloat = 0
    private var extreme: CGFloat
    private var rollAgain: CGFloat?
    private var held = false
    private var lastTrickEnd: CGFloat = -.infinity
    private var lastScreen: CGRect
    private var playAgainAfter: CGFloat = -.infinity

    var scale: CGFloat
    var playful = true
    var reduced = false

    init(pointer: CGPoint, screen: CGRect, scale: CGFloat = 1, now: CGFloat = 0) {
        self.scale = scale
        time = now
        lastActivity = now
        lastMove = now
        lastScreen = screen
        ball = pointer
        extreme = pointer.x
        let side: CGFloat = pointer.x > screen.midX ? 1 : -1
        cat = pointer - pt(side * 39, 23) * scale
        cat = cat.limited(to: safeArea(screen))
        lastFacing = side
        pose.ball = (pointer - cat) * (1 / scale)
        pose.angle = pose.ball.angle
    }

    // Keep the ears and sleeping tail on the active display. At a screen edge
    // the cat faces the pointer from inside, while the yarn stays at the edge.
    func safeArea(_ screen: CGRect) -> CGRect {
        let dx = min(53 * scale, screen.width * 0.35)
        let top = min(81 * scale, screen.height * 0.50)
        let bottom = min(17 * scale, screen.height * 0.25)
        return CGRect(
            x: screen.minX + dx, y: screen.minY + top,
            width: screen.width - 2 * dx, height: screen.height - top - bottom)
    }

    private mutating func wake(at t: CGFloat) {
        if pose.lie > 0.35 && t - lastActivity > 1 { wakeTime = t }
        lastActivity = t
    }

    mutating func perform(_ trick: Trick, at t: CGFloat, sign: CGFloat = 1) {
        wake(at: t)
        pose.trick = trick
        pose.progress = 0
        pose.turnSign = sign < 0 ? -1 : 1
        started = t
        rollAgain = nil
        lastTrickEnd = t + trick.duration
    }

    mutating func receive(_ input: Gesture, at t: CGFloat) {
        switch input {
        case .leftDown:
            held = true
            perform(.pounce, at: t)
        case .leftUp:
            held = false
            wake(at: t)
        case .rightDown:
            held = false
            perform(.swat, at: t)
        case .middleDown:
            if playful { perform(.meow, at: t) }
        case let .wheel(delta):
            guard abs(delta) > 0.01 else { return }
            if pose.trick == .roll && t - started < Trick.roll.duration {
                // One pending revolution at most, regardless of trackpad frequency.
                if t - started > 0.32 { rollAgain = delta }
                wake(at: t)
            } else {
                perform(.roll, at: t, sign: delta)
            }
        }
    }

    // Horizontal reversals in a short time window reproduce the teasing and
    // dizzy reactions. Vertical scrolling and hand tremor do not accumulate.
    private mutating func shake(at t: CGFloat) {
        if t - previousTurn > 0.52 {
            reversals.removeAll(keepingCapacity: true)
            direction = 0
        }
        let dx = ball.x - extreme
        if direction * dx > 0 {
            extreme = ball.x
            return
        }
        guard abs(dx) > 34 * scale else { return }
        if direction != 0 { reversals.append(t) }
        direction = dx > 0 ? 1 : -1
        previousTurn = t
        extreme = ball.x
        reversals.removeAll { t - $0 > 1.25 }
        guard playful && !held && !reduced && t >= playAgainAfter else { return }
        if reversals.count >= 6 && (pose.trick == .hearts || pose.trick == nil) {
            perform(.dizzy, at: t, sign: direction)
            playAgainAfter = t + 3.5
        } else if reversals.count >= 3 && pose.trick == nil {
            perform(.hearts, at: t, sign: direction)
        }
    }

    // Fall back to the physical button state if the application that received
    // the down event disappears before it can deliver the up event.
    mutating func releaseLostButton(at t: CGFloat) {
        if held && t - started > 0.16 { receive(.leftUp, at: t) }
    }

    mutating func step(to pointer: CGPoint, screen: CGRect, now t: CGFloat) {
        let dt = clamp(t - time, 0, 0.1)
        time = t
        let delta = pointer - ball
        ball = pointer
        let moved = delta.length >= 0.25
        let jump = screen != lastScreen || delta.length > max(460, screen.width * 0.58)
        lastScreen = screen
        if jump {
            cat = ball - pt(ball.x > screen.midX ? 51 : -51, 16) * scale
            extreme = ball.x
            direction = 0
            reversals.removeAll(keepingCapacity: true)
        }
        if moved {
            wake(at: t)
            lastMove = t
            if !jump {
                let roll = abs(delta.x) > abs(delta.y) ? delta.x : delta.y
                yarnRotation = shortArc(yarnRotation + roll / (13 * scale))
                shake(at: t)
            }
        }
        if held { wake(at: t) }
        if let trick = pose.trick {
            pose.progress = clamp((t - started) / trick.duration)
            if pose.progress >= 1 {
                if let next = rollAgain, trick == .roll {
                    perform(.roll, at: t, sign: next)
                } else {
                    pose.trick = nil
                    pose.progress = 0
                    rollAgain = nil
                }
            }
        }
        if !playful && [.meow, .hearts, .dizzy].contains(pose.trick) { pose.trick = nil }
        let idle = max(0, t - max(lastActivity, lastTrickEnd))
        let speedFactor = reduced ? 0.48 : 1.0
        let effect = pose.trick
        let tapping = effect == .swat || effect == .pounce
        let radius: CGFloat = held || tapping ? 34 : 47
        let deltaCat = (ball - cat) * (1 / scale)
        if abs(deltaCat.x) > 6 { lastFacing = deltaCat.x < 0 ? -1 : 1 }
        let desiredAngle = deltaCat.length > 5 ? deltaCat.angle : pose.angle
        let axis = pt(cos(desiredAngle), sin(desiredAngle))
        let bias = clamp((t - lastMove - 0.16) / 0.44)
        // Once the pointer stops, sidle into a three-quarter pose.
        let resting = pt(lastFacing * 0.83, 0.56)
        let aim = axis.lerp(resting, bias * (tapping || held ? 0 : 0.20))
        let destination = (ball - aim * (radius * scale)).limited(to: safeArea(screen))
        let old = cat
        let follow = tapping || held ? 0.044 : 0.078
        let distance = (destination - cat).length
        let playing = effect == .dizzy || effect == .hearts || effect == .roll
        if !(playing && distance < 96 * scale) {
            if distance > 0.2 && (idle < 1.5 || moved || jump || distance > 52 * scale) {
                cat = cat.lerp(destination, 1 - exp(-dt / follow))
            }
            cat = ball + (cat - ball).capped(191 * scale)
        }
        cat = cat.limited(to: safeArea(screen))
        let offset = (ball - cat) * (1 / scale)
        pose.ball = offset
        let speed = (cat - old).length / (max(0.001, dt) * scale)
        let goal = smooth(12, 250, speed)
        pose.running = mix(pose.running, goal, 1 - exp(-dt * 21))
        pose.stride = (pose.stride + dt * (2.6 + min(3.5, speed / 300)) * turn)
            .truncatingRemainder(dividingBy: turn)
        let angle = offset.length > 4 ? offset.angle : pose.angle
        // Finish a somersault in one direction even when the cursor is
        // shaking across the body. Reacquire the ball just before landing.
        let orient = playing ? smooth(0.74, 0.96, pose.progress) : 1
        let rotation = jump ? 1 : (1 - exp(-dt * 23)) * orient
        pose.angle = shortArc(pose.angle + shortArc(angle - pose.angle) * rotation)
        pose.clock = t
        pose.reduced = reduced
        let pace = 1 - exp(-dt * 22)
        pose.sit = mix(pose.sit, smooth(1.7, 2.15, idle), pace)
        pose.lie = mix(pose.lie, smooth(3.34, 4.02, idle), pace)
        pose.doze = mix(pose.doze, smooth(4.0, 4.4, idle), pace)
        pose.down = mix(pose.down, held ? 1 : 0, pace)
        let sinceWake = (t - wakeTime) / 0.32
        pose.wake = sinceWake < 1 ? sin(.pi * sinceWake) * speedFactor : 0
        let blinkPhase = t.truncatingRemainder(dividingBy: 3.61)
        pose.blink = envelope(blinkPhase, 1.13, 1.19, 1.25, 1.31)
    }

    var rate: Double {
        if time - lastMove < 0.19 || pose.running > 0.1 { return 60 }
        if pose.trick != nil || pose.wake > 0.01 { return 45 }
        if pose.doze > 0.99 { return reduced ? 1 : 5 }
        if (pose.sit > 0.01 && pose.sit < 0.99) || (pose.lie > 0.01 && pose.lie < 0.99) { return 30 }
        return reduced ? 8 : 15
    }
}
