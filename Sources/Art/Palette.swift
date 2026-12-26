import Foundation

struct Fur {
    let base: Int
    let patch: Int
    let stripe: Int
    let chin: Int
    let iris: Int
    let toe: Int
    let innerEar: Int
    var shade: Int { base.tinted(0x120e20, 0.19) }
    var seam: Int { dark ? base.tinted(0xf1e6f7, 0.18) : base.tinted(0x362237, 0.54) }
    var dark: Bool { base < 0x484848 }
    var lid: Int { dark ? iris : 0x382435 }
}

extension Coat {
    var colors: Fur {
        switch self {
        case .ink:
            return Fur(
                base: 0x100f16, patch: 0x100f16, stripe: 0x100f16, chin: 0x100f16,
                iris: 0xffbe48, toe: 0x100f16, innerEar: 0x352c3d)
        case .snow:
            return Fur(
                base: 0xfffaf2, patch: 0xfffaf2, stripe: 0xecdede, chin: 0xffffff,
                iris: 0x56bad3, toe: 0xfffaf2, innerEar: 0xf3b7b1)
        case .marmalade:
            return Fur(
                base: 0xfa9c42, patch: 0xffb154, stripe: 0xd66126, chin: 0xfff0cf,
                iris: 0xbdde66, toe: 0xfff1da, innerEar: 0xe87b60)
        case .blue:
            return Fur(
                base: 0x7b89a5, patch: 0x68758b, stripe: 0x4d5875, chin: 0xbccddd,
                iris: 0x89e3bc, toe: 0xbccddd, innerEar: 0xc89aa6)
        case .tuxedo:
            return Fur(
                base: 0x222435, patch: 0x212335, stripe: 0x171926, chin: 0xfff9f0,
                iris: 0xfbd35d, toe: 0xfffcf5, innerEar: 0x875768)
        case .calico:
            return Fur(
                base: 0xfff1db, patch: 0xe99040, stripe: 0x352c38, chin: 0xfff9ea,
                iris: 0xf7bf54, toe: 0xfff8eb, innerEar: 0xea9a83)
        case .seal:
            return Fur(
                base: 0xe6cbab, patch: 0x624444, stripe: 0x46303a, chin: 0x75544c,
                iris: 0x6bd0fb, toe: 0x533a3d, innerEar: 0xb57f75)
        }
    }
}

extension Yarn {
    var tint: Int {
        switch self {
        case .charcoal: return 0x24202b
        case .berry: return 0xee4867
        case .tangerine: return 0xff8546
        case .honey: return 0xffc23c
        case .mint: return 0x2ab998
        case .sky: return 0x509bf2
        case .lilac: return 0xa378eb
        }
    }
}
