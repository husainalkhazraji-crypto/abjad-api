import SwiftUI
import UIKit

// MARK: - القرآن الكريم

struct QuranView: View {
    @EnvironmentObject var quran: QuranStore
    @AppStorage("ta400") private var ta400 = false
    @State private var text = "786"
    @State private var fullOnly = false
    @State private var selected: QuranStore.Phrase?

    private let shownLimit = 300

    var body: some View {
        NavigationStack {
            List {
                Section {
                    TextField("اكتب الرقم", text: $text)
                        .keyboardType(.numberPad)
                        .font(.title2)
                    Picker("نوع النتائج", selection: $fullOnly) {
                        Text("مقاطع وآيات").tag(false)
                        Text("آيات كاملة بس").tag(true)
                    }
                    .pickerStyle(.segmented)
                } footer: {
                    Text("يطلعلك كل مقطع من القرآن (من كلمة لحد خمس كلمات متتالية) وكل آية كاملة مجموعها يساوي هذا الرقم. اضغط على أي نتيجة حتى تشوف الآية.")
                }

                if !quran.ready {
                    Section {
                        HStack(spacing: 12) {
                            ProgressView()
                            Text("جاري تجهيز نص القرآن…")
                        }
                    }
                } else if quran.failed {
                    Section { Text("نص القرآن ما موجود داخل التطبيق.") }
                } else if let n = Abjad.parseNumber(text), n > 0 {
                    let res = quran.results(value: n, ta400: ta400, fullOnly: fullOnly)
                    Section {
                        if res.isEmpty {
                            Text("ماكو مقطع بهذا العدد.").foregroundStyle(.secondary)
                        }
                        ForEach(res.prefix(shownLimit)) { p in
                            Button {
                                selected = p
                            } label: {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(p.text)
                                        .font(.title3)
                                        .foregroundStyle(.primary)
                                        .multilineTextAlignment(.leading)
                                    Text(caption(p))
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                            }
                        }
                    } header: {
                        Text("النتائج: \(ar(res.count))" + (res.count > shownLimit ? " (معروض أول \(ar(shownLimit)))" : ""))
                            .font(.headline)
                            .foregroundStyle(Theme.gold)
                    }
                }

                Section {
                    Link("نص القرآن من مشروع تنزيل — tanzil.net", destination: URL(string: "https://tanzil.net")!)
                        .font(.footnote)
                }
            }
            .navigationTitle("القرآن الكريم")
            .scrollDismissesKeyboard(.immediately)
            .onAppear { quran.loadIfNeeded() }
            .sheet(item: $selected) { p in
                PhraseDetail(phrase: p)
                    .environmentObject(quran)
                    .environment(\.layoutDirection, .rightToLeft)
            }
        }
    }

    private func caption(_ p: QuranStore.Phrase) -> String {
        var s = p.isFullAyah ? "آية كاملة · " : "\(ar(p.words)) كلمات · "
        if p.words == 1 && !p.isFullAyah { s = "كلمة واحدة · " }
        s += quran.reference(p.refs[0])
        if p.refs.count > 1 { s += " · تكررت \(ar(p.refs.count)) مرات" }
        return s
    }
}

struct PhraseDetail: View {
    @EnvironmentObject var quran: QuranStore
    @Environment(\.dismiss) private var dismiss
    let phrase: QuranStore.Phrase

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Text(phrase.text).font(.title2.bold())
                    Text("العدد: \(ar(Abjad.value(phrase.text, ta400: false)))")
                        .foregroundStyle(Theme.gold)
                }
                Section("موجودة بـ \(ar(phrase.refs.count)) آية") {
                    ForEach(phrase.refs.prefix(100), id: \.self) { i in
                        VStack(alignment: .leading, spacing: 6) {
                            Text(quran.reference(i)).font(.caption).foregroundStyle(Theme.gold)
                            Text(quran.ayat[i].text).font(.body)
                        }
                        .contextMenu {
                            Button {
                                UIPasteboard.general.string = "\(quran.ayat[i].text) [\(quran.reference(i))]"
                            } label: {
                                Label("نسخ الآية", systemImage: "doc.on.doc")
                            }
                        }
                    }
                }
            }
            .navigationTitle("المقطع")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("تم") { dismiss() }
                }
            }
        }
    }
}

// MARK: - جمل بالرقم (تركيب كلمتين أو ثلاث)

struct CombosView: View {
    @EnvironmentObject var store: WordStore
    @AppStorage("ta400") private var ta400 = false
    @State private var text = "92"
    @State private var first = ""
    @State private var count = 2
    @State private var userOnly = false
    @State private var results: [[String]] = []
    @State private var searching = false
    @State private var searched = false

    private let limit = 200

    var body: some View {
        NavigationStack {
            List {
                Section {
                    TextField("اكتب الرقم", text: $text)
                        .keyboardType(.numberPad)
                        .font(.title2)
                    Picker("عدد الكلمات", selection: $count) {
                        Text("كلمتين").tag(2)
                        Text("ثلاث كلمات").tag(3)
                    }
                    .pickerStyle(.segmented)
                    Picker("الكلمات من", selection: $userOnly) {
                        Text("المختارة + كلماتي").tag(false)
                        Text("كلماتي بس").tag(true)
                    }
                    .pickerStyle(.segmented)
                    TextField("كلمة أولى ثابتة (اختياري) مثل: يا، عبد", text: $first)
                    Button {
                        search()
                    } label: {
                        HStack {
                            Text("ابحث")
                            if searching { Spacer(); ProgressView() }
                        }
                    }
                    .disabled(searching || !store.ready || (Abjad.parseNumber(text) ?? 0) <= 0)
                } footer: {
                    Text("يركّب كلمات من القائمة إلى أن يصير مجموعها نفس الرقم. الكلمات المختارة هي الأسماء وأسماء الله الحسنى والعبارات.")
                }

                if searched && !searching {
                    Section {
                        if results.isEmpty {
                            Text("ماكو تركيبة توصل لهذا الرقم.").foregroundStyle(.secondary)
                        }
                        ForEach(Array(results.enumerated()), id: \.offset) { _, words in
                            VStack(alignment: .leading, spacing: 4) {
                                Text(words.joined(separator: " ")).font(.title3)
                                Text(words.map { ar(Abjad.value($0, ta400: ta400)) }.joined(separator: " + "))
                                    .font(.caption)
                                    .foregroundStyle(Theme.gold)
                            }
                            .contextMenu {
                                Button {
                                    UIPasteboard.general.string = words.joined(separator: " ")
                                } label: {
                                    Label("نسخ", systemImage: "doc.on.doc")
                                }
                            }
                        }
                    } header: {
                        Text("التركيبات: \(ar(results.count))" + (results.count >= limit ? " (أول \(ar(limit)))" : ""))
                            .font(.headline)
                            .foregroundStyle(Theme.gold)
                    }
                }
            }
            .navigationTitle("جمل بالرقم")
            .scrollDismissesKeyboard(.immediately)
        }
    }

    private func search() {
        guard let target = Abjad.parseNumber(text), target > 0 else { return }
        let pool = userOnly ? store.userWords : store.userWords + store.curated
        let fixed = first.trimmingCharacters(in: .whitespaces)
        let n = count, t4 = ta400, lim = limit
        searching = true
        Task {
            let r = await Task.detached(priority: .userInitiated) {
                Combos.find(target: target, pool: pool, count: n, first: fixed.isEmpty ? nil : fixed, ta400: t4, limit: lim)
            }.value
            results = r
            searched = true
            searching = false
        }
    }
}

enum Combos {
    // تركيبات بدون تكرار نفس الكلمة وبدون تكرار نفس التركيبة بترتيب مختلف
    static func find(target: Int, pool: [String], count: Int, first: String?, ta400: Bool, limit: Int) -> [[String]] {
        var seen = Set<String>()
        let words = pool.filter { seen.insert($0).inserted }
        let vals = words.map { Abjad.value($0, ta400: ta400) }
        var byValue: [Int: [Int]] = [:]
        for (i, v) in vals.enumerated() where v > 0 { byValue[v, default: []].append(i) }

        var out: [[String]] = []
        var prefix: [String] = []
        var need = target
        var k = count
        if let f = first {
            prefix = [f]
            need -= Abjad.value(f, ta400: ta400)
            k -= 1
        }
        guard need > 0 else { return [] }

        switch k {
        case 1:
            for i in byValue[need] ?? [] {
                out.append(prefix + [words[i]])
                if out.count >= limit { return out }
            }
        case 2:
            for i in words.indices where vals[i] > 0 && vals[i] < need {
                for j in byValue[need - vals[i]] ?? [] where j > i {
                    out.append(prefix + [words[i], words[j]])
                    if out.count >= limit { return out }
                }
            }
        default:
            for i in words.indices where vals[i] > 0 && vals[i] < need {
                for j in words.indices where j > i && vals[j] > 0 && vals[i] + vals[j] < need {
                    for m in byValue[need - vals[i] - vals[j]] ?? [] where m > j {
                        out.append(prefix + [words[i], words[j], words[m]])
                        if out.count >= limit { return out }
                    }
                }
            }
        }
        return out
    }
}
