import Foundation

enum Coat: String, CaseIterable, Codable {
    case ink, snow, marmalade, blue, tuxedo, calico, seal

    var title: String {
        switch self {
        case .ink: return "小黑"
        case .snow: return "雪球"
        case .marmalade: return "橘子"
        case .blue: return "蓝灰"
        case .tuxedo: return "奶牛"
        case .calico: return "三花"
        case .seal: return "暹罗"
        }
    }
}

enum Yarn: String, CaseIterable, Codable {
    case charcoal, berry, tangerine, honey, mint, sky, lilac

    var title: String {
        switch self {
        case .charcoal: return "黑芝麻"
        case .berry: return "草莓红"
        case .tangerine: return "蜜柑橙"
        case .honey: return "蜂蜜黄"
        case .mint: return "薄荷绿"
        case .sky: return "晴空蓝"
        case .lilac: return "丁香紫"
        }
    }
}

enum PetSize: String, CaseIterable, Codable {
    case mini, standard, big, giant

    var title: String {
        switch self {
        case .mini: return "迷你"
        case .standard: return "标准"
        case .big: return "大号"
        case .giant: return "特大"
        }
    }

    var scale: CGFloat {
        switch self {
        case .mini: return 0.74
        case .standard: return 1
        case .big: return 1.32
        case .giant: return 1.68
        }
    }
}

struct Appearance: Equatable, Codable {
    var coat: Coat = .ink
    var yarn: Yarn = .charcoal
    var size: PetSize = .standard
    var visible = true
    var playful = true

    static let defaultsKey = "companion.preferences.v1"

    static func read(from defaults: UserDefaults) -> Self {
        guard let data = defaults.data(forKey: defaultsKey),
            let value = try? JSONDecoder().decode(Self.self, from: data)
        else { return Self() }
        return value
    }

    func save(to defaults: UserDefaults) {
        if let data = try? JSONEncoder().encode(self) {
            defaults.set(data, forKey: Self.defaultsKey)
        }
    }
}
