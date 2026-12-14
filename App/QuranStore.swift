import Foundation
import SwiftUI

// القرآن الكريم: يحسب عدد كل آية، وكل مقطع متتالي من كلمة لحد خمس كلمات داخل الآية.
// النص من مشروع تنزيل (tanzil.net) — النسخة الإملائية بدون تشكيل.
@MainActor
final class QuranStore: ObservableObject {
    struct Ayah {
        let sura: Int
        let aya: Int
        let text: String
    }

    struct Phrase: Identifiable {
        let id: Int
        let text: String
        let words: Int
        let isFullAyah: Bool
        let refs: [Int]          // أرقام الآيات (فهرس داخل ayat)
    }

    struct Built {
        var ayat: [Ayah] = []
        var phrases: [Phrase] = []
        var index5: [Int: [Int]] = [:]
        var index400: [Int: [Int]] = [:]
    }

    @Published private(set) var ready = false
    @Published private(set) var failed = false
    private var loading = false
    private var data = Built()

    var ayat: [Ayah] { data.ayat }

    func loadIfNeeded() {
        guard !ready, !loading else { return }
        loading = true
        Task {
            let built = await Task.detached(priority: .userInitiated) { QuranStore.build() }.value
            data = built
            failed = built.ayat.isEmpty
            ready = true
            loading = false
        }
    }

    nonisolated static func build() -> Built {
        var b = Built()
        guard let url = Bundle.main.url(forResource: "quran", withExtension: "txt"),
              let text = try? String(contentsOf: url, encoding: .utf8) else { return b }

        for line in text.split(separator: "\n") {
            let parts = line.split(separator: "|", maxSplits: 2, omittingEmptySubsequences: false)
            guard parts.count == 3, let s = Int(parts[0]), let a = Int(parts[1]) else { continue }
            b.ayat.append(Ayah(sura: s, aya: a, text: parts[2].trimmingCharacters(in: .whitespaces)))
        }

        var idByText: [String: Int] = [:]
        var texts: [String] = []
        var counts: [Int] = []
        var full: [Bool] = []
        var refs: [[Int]] = []
        var v5: [Int] = []
        var v4: [Int] = []

        func add(_ t: String, words: Int, isFull: Bool, ayah: Int, val5: Int, val4: Int) {
            if let id = idByText[t] {
                if refs[id].last != ayah { refs[id].append(ayah) }
                if isFull { full[id] = true }
                return
            }
            idByText[t] = texts.count
            texts.append(t)
            counts.append(words)
            full.append(isFull)
            refs.append([ayah])
            v5.append(val5)
            v4.append(val4)
        }

        for (ai, ay) in b.ayat.enumerated() {
            let ws = ay.text.split(separator: " ").map(String.init)
            let a5 = ws.map { Abjad.value($0, ta400: false) }
            let a4 = ws.map { Abjad.value($0, ta400: true) }
            for start in 0..<ws.count {
                var s5 = 0, s4 = 0
                for n in 1...5 {
                    let end = start + n
                    if end > ws.count { break }
                    s5 += a5[end - 1]
                    s4 += a4[end - 1]
                    add(ws[start..<end].joined(separator: " "), words: n, isFull: n == ws.count,
                        ayah: ai, val5: s5, val4: s4)
                }
            }
            if ws.count > 5 {
                add(ws.joined(separator: " "), words: ws.count, isFull: true, ayah: ai,
                    val5: a5.reduce(0, +), val4: a4.reduce(0, +))
            }
        }

        b.phrases.reserveCapacity(texts.count)
        for i in 0..<texts.count {
            b.phrases.append(Phrase(id: i, text: texts[i], words: counts[i], isFullAyah: full[i], refs: refs[i]))
            b.index5[v5[i], default: []].append(i)
            b.index400[v4[i], default: []].append(i)
        }
        return b
    }

    // النتائج مرتبة: الأقصر أول، وبعدين حسب ترتيب المصحف
    func results(value: Int, ta400: Bool, fullOnly: Bool) -> [Phrase] {
        let ids = (ta400 ? data.index400 : data.index5)[value] ?? []
        return ids.map { data.phrases[$0] }
            .filter { !fullOnly || $0.isFullAyah }
            .sorted { ($0.words, $0.refs[0]) < ($1.words, $1.refs[0]) }
    }

    func reference(_ ayahIndex: Int) -> String {
        let a = data.ayat[ayahIndex]
        return "\(Surahs.name(a.sura)) \(ar(a.aya))"
    }
}

enum Surahs {
    static let names = [
        "الفاتحة", "البقرة", "آل عمران", "النساء", "المائدة", "الأنعام", "الأعراف", "الأنفال", "التوبة", "يونس",
        "هود", "يوسف", "الرعد", "إبراهيم", "الحجر", "النحل", "الإسراء", "الكهف", "مريم", "طه",
        "الأنبياء", "الحج", "المؤمنون", "النور", "الفرقان", "الشعراء", "النمل", "القصص", "العنكبوت", "الروم",
        "لقمان", "السجدة", "الأحزاب", "سبأ", "فاطر", "يس", "الصافات", "ص", "الزمر", "غافر",
        "فصلت", "الشورى", "الزخرف", "الدخان", "الجاثية", "الأحقاف", "محمد", "الفتح", "الحجرات", "ق",
        "الذاريات", "الطور", "النجم", "القمر", "الرحمن", "الواقعة", "الحديد", "المجادلة", "الحشر", "الممتحنة",
        "الصف", "الجمعة", "المنافقون", "التغابن", "الطلاق", "التحريم", "الملك", "القلم", "الحاقة", "المعارج",
        "نوح", "الجن", "المزمل", "المدثر", "القيامة", "الإنسان", "المرسلات", "النبأ", "النازعات", "عبس",
        "التكوير", "الانفطار", "المطففين", "الانشقاق", "البروج", "الطارق", "الأعلى", "الغاشية", "الفجر", "البلد",
        "الشمس", "الليل", "الضحى", "الشرح", "التين", "العلق", "القدر", "البينة", "الزلزلة", "العاديات",
        "القارعة", "التكاثر", "العصر", "الهمزة", "الفيل", "قريش", "الماعون", "الكوثر", "الكافرون", "النصر",
        "المسد", "الإخلاص", "الفلق", "الناس",
    ]

    static func name(_ n: Int) -> String {
        (1...names.count).contains(n) ? "سورة \(names[n - 1])" : "سورة \(n)"
    }
}
