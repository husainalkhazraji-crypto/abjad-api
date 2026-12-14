import Foundation
import SwiftUI

// القاموس: الكلمات المختارة + آلاف الكلمات العربية + كلماتك اللي تضيفها
@MainActor
final class WordStore: ObservableObject {
    @Published private(set) var ready = false
    @Published private(set) var count = 0
    @Published private(set) var userWords: [String] = []
    private(set) var curated: [String] = []   // الكلمات المختارة (أسماء، أسماء الله، عبارات)

    private var bundled: [String] = []
    private var index5: [Int: [String]] = [:]
    private var index400: [Int: [String]] = [:]
    private var keys5: [Int] = []
    private var keys400: [Int] = []
    private let userKey = "userWords"

    init() {
        userWords = UserDefaults.standard.stringArray(forKey: userKey) ?? []
        Task { await load() }
    }

    nonisolated static func split(_ text: String) -> [String] {
        text.split(whereSeparator: { $0 == "\n" || $0 == "\r" || $0 == "،" || $0 == "," || $0 == "\r\n" })
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
    }

    nonisolated static func readList(_ name: String) -> [String] {
        guard let url = Bundle.main.url(forResource: name, withExtension: "txt"),
              let text = try? String(contentsOf: url, encoding: .utf8) else { return [] }
        return split(text)
    }

    nonisolated static func buildIndex(_ words: [String]) -> (a: [Int: [String]], b: [Int: [String]], count: Int) {
        var seen = Set<String>()
        var a: [Int: [String]] = [:]
        var b: [Int: [String]] = [:]
        for w in words where seen.insert(w).inserted {
            let v5 = Abjad.value(w, ta400: false)
            if v5 > 0 { a[v5, default: []].append(w) }
            let v4 = Abjad.value(w, ta400: true)
            if v4 > 0 { b[v4, default: []].append(w) }
        }
        return (a, b, seen.count)
    }

    private func load() async {
        let lists = await Task.detached(priority: .userInitiated) {
            (WordStore.readList("base"), WordStore.readList("freq"))
        }.value
        var seen = Set<String>()
        curated = lists.0.filter { seen.insert($0).inserted }
        bundled = lists.0 + lists.1
        await rebuild()
    }

    private func rebuild() async {
        let all = userWords + bundled
        let r = await Task.detached(priority: .userInitiated) { WordStore.buildIndex(all) }.value
        index5 = r.a
        index400 = r.b
        keys5 = r.a.keys.sorted()
        keys400 = r.b.keys.sorted()
        count = r.count
        ready = true
    }

    func words(for value: Int, ta400: Bool) -> [String] {
        (ta400 ? index400 : index5)[value] ?? []
    }

    // أقرب أعداد موجودة بالقاموس إذا ماكو كلمة بنفس العدد
    func nearest(to value: Int, ta400: Bool, limit: Int = 4) -> [Int] {
        let keys = ta400 ? keys400 : keys5
        return Array(keys.sorted { abs($0 - value) < abs($1 - value) }.prefix(limit)).sorted()
    }

    // يضيف كلمة وحدة أو قائمة ملصوقة (كل كلمة بسطر أو بينها فارزة)
    func add(_ text: String) -> Int {
        let existing = Set(userWords)
        var added: [String] = []
        var seen = Set<String>()
        for w in WordStore.split(text) where Abjad.value(w, ta400: false) > 0 && !existing.contains(w) && seen.insert(w).inserted {
            added.append(w)
        }
        guard !added.isEmpty else { return 0 }
        userWords.insert(contentsOf: added, at: 0)
        save()
        Task { await rebuild() }
        return added.count
    }

    func remove(at offsets: IndexSet) {
        userWords.remove(atOffsets: offsets)
        save()
        Task { await rebuild() }
    }

    private func save() {
        UserDefaults.standard.set(userWords, forKey: userKey)
    }
}
