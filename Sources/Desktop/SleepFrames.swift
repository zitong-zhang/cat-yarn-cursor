import AppKit
import QuartzCore

// While asleep the breathing and floating letters repeat. Render a small,
// transparent loop once, and let the compositor play it. No drawing timer
// runs while the two panels are hidden.
final class SleepFrames {
    private struct Key: Equatable {
        let coat: Coat
        let size: PetSize
        let density: CGFloat
        let facesRight: Bool
        let still: Bool
    }

    private var key: Key?
    private var frames = [CGImage]()
    private let sprite = CALayer()
    private let period: CGFloat = 1 / 0.46
    private let anchor = pt(40, 69)
    private let frameSize = CGSize(width: 80, height: 82)
    private(set) var isShowing = false

    func start(on host: CALayer, pose: Pose, appearance: Appearance, density: CGFloat, feet: CGPoint) {
        let newKey = Key(
            coat: appearance.coat, size: appearance.size, density: density,
            facesRight: cosine(pose.angle) >= 0, still: pose.reduced)
        if isShowing && newKey == key { return }
        stop()
        let scale = appearance.size.scale
        let width = Int(ceil(frameSize.width * scale * density))
        let height = Int(ceil(frameSize.height * scale * density))
        if key != newKey {
            frames.removeAll(keepingCapacity: true)
            let count = pose.reduced ? 1 : 14
            let painter = CatArt(coat: appearance.coat)
            for i in 0..<count {
                guard
                    let ctx = CGContext(
                        data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
                        space: CGColorSpace(name: CGColorSpace.sRGB)!,
                        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
                else { return }
                ctx.translateBy(x: 0, y: CGFloat(height))
                ctx.scaleBy(x: density, y: -density)
                var p = Pose(clock: period * CGFloat(i) / CGFloat(count), angle: pose.angle)
                p.sit = 1
                p.lie = 1
                p.doze = 1
                p.reduced = pose.reduced
                painter.draw(Brush(ctx), pose: p, at: anchor * scale, scale: scale)
                guard let frame = ctx.makeImage() else { return }
                frames.append(frame)
            }
            key = newKey
        }
        guard let first = frames.first else { return }
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        sprite.contentsScale = density
        sprite.frame = CGRect(
            origin: feet - anchor * scale,
            size: CGSize(width: CGFloat(width) / density, height: CGFloat(height) / density))
        sprite.contents = first
        host.addSublayer(sprite)
        if frames.count > 1 {
            let loop = CAKeyframeAnimation(keyPath: "contents")
            loop.calculationMode = .discrete
            loop.values = frames
            loop.duration = period
            loop.repeatCount = .infinity
            sprite.add(loop, forKey: "nap")
        }
        CATransaction.commit()
        isShowing = true
    }

    func stop() {
        guard isShowing else { return }
        isShowing = false
        sprite.removeAllAnimations()
        sprite.removeFromSuperlayer()
        sprite.contents = nil
    }
}
