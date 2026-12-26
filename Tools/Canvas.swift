import AppKit
import ImageIO
import UniformTypeIdentifiers

enum Canvas {
    static func png(
        _ name: String, width: CGFloat, height: CGFloat, scale: CGFloat = 2,
        draw: (Brush) -> Void
    ) {
        let g = CGContext(
            data: nil, width: Int(width * scale), height: Int(height * scale),
            bitsPerComponent: 8, bytesPerRow: 0,
            space: CGColorSpace(name: CGColorSpace.sRGB)!,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        g.translateBy(x: 0, y: height * scale)
        g.scaleBy(x: scale, y: -scale)
        draw(Brush(g))
        let url = URL(fileURLWithPath: name)
        let dest = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil)!
        CGImageDestinationAddImage(dest, g.makeImage()!, nil)
        precondition(CGImageDestinationFinalize(dest))
    }
}
