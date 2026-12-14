import Foundation

// حساب الأبجد الكبير (الجُمّل الكبير) — الترتيب المشرقي
enum Abjad {
    static let table: [UInt32: Int] = {
        let pairs: [(String, Int)] = [
            ("اأإآءٱ", 1), ("ب", 2), ("ج", 3), ("د", 4), ("هة", 5), ("وؤ", 6), ("ز", 7), ("ح", 8), ("ط", 9),
            ("يىئی", 10), ("كک", 20), ("ل", 30), ("م", 40), ("ن", 50), ("س", 60), ("ع", 70), ("ف", 80), ("ص", 90),
            ("ق", 100), ("ر", 200), ("ش", 300), ("ت", 400), ("ث", 500), ("خ", 600), ("ذ", 700), ("ض", 800),
            ("ظ", 900), ("غ", 1000),
            // حروف فارسية/عراقية تنحسب على أصلها
            ("پ", 2), ("چ", 3), ("ژ", 7), ("گ", 20), ("ڤ", 80),
        ]
        var t: [UInt32: Int] = [:]
        for (letters, v) in pairs { for s in letters.unicodeScalars { t[s.value] = v } }
        return t
    }()

    static let taMarbuta: UInt32 = 0x0629

    struct Letter: Identifiable {
        let id: Int
        let letter: String
        let value: Int
    }

    // التشكيل والتطويل والمسافات تنتجاهل تلقائياً لأن ما إلها قيمة بالجدول
    static func value(_ text: String, ta400: Bool) -> Int {
        var total = 0
        for s in text.unicodeScalars {
            guard let v = table[s.value] else { continue }
            total += (s.value == taMarbuta && ta400) ? 400 : v
        }
        return total
    }

    static func letters(_ text: String, ta400: Bool) -> [Letter] {
        var out: [Letter] = []
        for s in text.unicodeScalars {
            guard let v = table[s.value] else { continue }
            let value = (s.value == taMarbuta && ta400) ? 400 : v
            out.append(Letter(id: out.count, letter: String(s), value: value))
        }
        return out
    }

    // يقبل الأرقام الإنگليزية والعربية (٠١٢) والفارسية (۰۱۲)
    static func parseNumber(_ text: String) -> Int? {
        var digits = ""
        for s in text.unicodeScalars {
            switch s.value {
            case 0x30...0x39: digits.append(Character(s))
            case 0x660...0x669: digits.append(Character(UnicodeScalar(s.value - 0x660 + 0x30)!))
            case 0x6F0...0x6F9: digits.append(Character(UnicodeScalar(s.value - 0x6F0 + 0x30)!))
            default: continue
            }
        }
        return Int(digits)
    }
}
