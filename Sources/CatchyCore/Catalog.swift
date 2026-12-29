import Foundation

public enum CosmeticKind: String, CaseIterable, Codable, Sendable { case cup, face, background, effect, sleeve }

public enum Unlock: Equatable, Sendable {
    case free
    case coins(Int)
    case gems(Int)
    case level(Int)
    case iap(String)
    case daily
    case achievement(String)
    case bundle(String)
}

public enum Rarity: String, Sendable { case common, special, premium, legendary }

public struct Cosmetic: Equatable, Sendable, Identifiable {
    public let id: String
    public let kind: CosmeticKind
    public let en: String
    public let ar: String
    public let unlock: Unlock
    public let rarity: Rarity
    public let personalityEN: String
    public let personalityAR: String
    public init(_ id: String, _ kind: CosmeticKind, _ en: String, _ ar: String, _ unlock: Unlock, _ rarity: Rarity = .common, _ pEN: String = "", _ pAR: String = "") {
        self.id = id; self.kind = kind; self.en = en; self.ar = ar; self.unlock = unlock; self.rarity = rarity; personalityEN = pEN; personalityAR = pAR
    }
    public var key: String { "\(kind.rawValue).\(id)" }
}

public enum Catalog {
    public static let cups: [Cosmetic] = [
        .init("classic", .cup, "Classic Coffee Cup", "كوب القهوة الكلاسيكي", .free, .common, "Warm, calm and always ready.", "دافئ وهادئ ومستعد دائمًا."),
        .init("strawberry", .cup, "Strawberry Cup", "كوب الفراولة", .coins(500), .common, "Sweet and a little shy.", "لطيف وخجول قليلًا."),
        .init("chocolate", .cup, "Chocolate Cup", "كوب الشوكولاتة", .coins(800), .common, "Rich, cosy and generous.", "غني ودافئ وكريم."),
        .init("matcha", .cup, "Matcha Cup", "كوب الماتشا", .coins(1000), .common, "Zen master of catching.", "سيد الهدوء في الالتقاط."),
        .init("blueberry", .cup, "Blueberry Cup", "كوب التوت الأزرق", .coins(1200), .common, "Bouncy and full of energy.", "نشيط ومليء بالحيوية."),
        .init("lemon", .cup, "Lemon Cup", "كوب الليمون", .level(5), .common, "Zesty and super quick.", "منعش وسريع جدًا."),
        .init("watermelon", .cup, "Watermelon Cup", "كوب البطيخ", .coins(1500), .special, "Summer vibes all year.", "أجواء الصيف طوال العام."),
        .init("bubblegum", .cup, "Bubblegum Cup", "كوب العلكة", .daily, .special, "Pops with joy. Day 7 gift!", "ينفجر فرحًا. هدية اليوم السابع!"),
        .init("ocean", .cup, "Ocean Cup", "كوب المحيط", .coins(2000), .special, "Rides every wave.", "يركب كل موجة."),
        .init("christmas", .cup, "Christmas Cup", "كوب الشتاء الأحمر", .gems(150), .special, "Snowy, jolly and bright.", "مثلج ومرح ومشرق."),
        .init("halloween", .cup, "Pumpkin Cup", "كوب اليقطين", .gems(150), .special, "Spooky but sweet.", "مخيف قليلًا لكنه لطيف."),
        .init("rainbow", .cup, "Rainbow Cup", "كوب قوس قزح", .achievement("score1000"), .special, "Earned by reaching 1,000 points.", "تحصل عليه بالوصول إلى ١٠٠٠ نقطة."),
        .init("sakura", .cup, "Sakura Cup", "كوب الساكورا", .iap("cup.basic"), .common, "Soft as spring petals.", "ناعم كبتلات الربيع."),
        .init("galaxy", .cup, "Galaxy Cup", "كوب المجرة", .iap("cup.special"), .special, "Full of shooting stars.", "مليء بالشهب."),
        .init("diamond", .cup, "Diamond Cup", "كوب الألماس", .iap("cup.premium"), .premium, "Sparkles with every catch.", "يتلألأ مع كل التقاطة."),
        .init("golden", .cup, "Golden Crown Cup", "كوب التاج الذهبي", .iap("cup.legendary"), .legendary, "Royalty of the catch.", "ملك الالتقاط."),
        .init("sunflower", .cup, "Sunflower Cup", "كوب دوار الشمس", .bundle("starter"), .special, "Starter Bundle exclusive.", "حصري لحزمة البداية."),
        .init("cottoncandy", .cup, "Cotton Candy Cup", "كوب غزل البنات", .bundle("premium"), .premium, "Premium Bundle exclusive.", "حصري للحزمة المميزة."),
        .init("mintchoco", .cup, "Mint Choco Cup", "كوب النعناع بالشوكولاتة", .bundle("premium"), .premium, "Premium Bundle exclusive.", "حصري للحزمة المميزة."),
        .init("peach", .cup, "Peach Cup", "كوب الخوخ", .bundle("premium"), .premium, "Premium Bundle exclusive.", "حصري للحزمة المميزة."),
    ]
    public static let faces: [Cosmetic] = [
        .init("smile", .face, "Happy", "سعيد", .free),
        .init("wink", .face, "Wink", "غمزة", .coins(300)),
        .init("cat", .face, "Kitty", "قطة", .coins(500)),
        .init("starry", .face, "Starry Eyes", "عيون نجمية", .level(10), .special),
        .init("love", .face, "In Love", "عاشق", .gems(80), .special),
        .init("cool", .face, "Cool Shades", "نظارة رائعة", .gems(120), .premium),
    ]
    public static let backgrounds: [Cosmetic] = [
        .init("sunny", .background, "Sunny Meadow", "المرج المشمس", .free),
        .init("sunset", .background, "Candy Sunset", "غروب الحلوى", .coins(1000)),
        .init("ocean", .background, "Ocean Breeze", "نسيم البحر", .coins(1500)),
        .init("sakura", .background, "Sakura Park", "حديقة الساكورا", .level(8), .special),
        .init("snow", .background, "Snow Day", "يوم الثلج", .coins(2500), .special),
        .init("night", .background, "Starry Night", "ليلة النجوم", .gems(200), .premium),
    ]
    public static let effects: [Cosmetic] = [
        .init("sparkle", .effect, "Golden Sparkle", "بريق ذهبي", .free),
        .init("hearts", .effect, "Hearts", "قلوب", .coins(400)),
        .init("stars", .effect, "Stars", "نجوم", .level(12), .special),
        .init("confetti", .effect, "Confetti", "قصاصات ملونة", .gems(100), .premium),
    ]
    public static let sleeves: [Cosmetic] = [
        .init("mint", .sleeve, "Mint Sleeve", "كم نعناعي", .free),
        .init("pink", .sleeve, "Pink Hoodie", "هودي وردي", .coins(300)),
        .init("denim", .sleeve, "Denim Jacket", "سترة جينز", .coins(600)),
        .init("stripes", .sleeve, "Sailor Stripes", "خطوط البحار", .level(6), .special),
        .init("gold", .sleeve, "Golden Sleeve + Bracelet", "كم ذهبي مع سوار", .gems(150), .premium),
    ]
    public static func items(_ kind: CosmeticKind) -> [Cosmetic] {
        switch kind {
        case .cup: return cups
        case .face: return faces
        case .background: return backgrounds
        case .effect: return effects
        case .sleeve: return sleeves
        }
    }
    public static func item(_ kind: CosmeticKind, _ id: String) -> Cosmetic? { items(kind).first { $0.id == id } }
}
