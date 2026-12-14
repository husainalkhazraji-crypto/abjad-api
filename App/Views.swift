import SwiftUI
import UIKit

@main
struct AbjadApp: App {
    @StateObject private var store = WordStore()
    @StateObject private var quran = QuranStore()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(store)
                .environmentObject(quran)
                .onAppear { quran.loadIfNeeded() }
                .environment(\.layoutDirection, .rightToLeft)
                .preferredColorScheme(.dark)
                .tint(Theme.gold)
        }
    }
}

enum Theme {
    static let gold = Color(red: 0.906, green: 0.741, blue: 0.333)
    static let deep = Color(red: 0.086, green: 0.071, blue: 0.165)
}

private let arabicFormatter: NumberFormatter = {
    let f = NumberFormatter()
    f.locale = Locale(identifier: "ar_IQ")
    f.numberStyle = .decimal
    return f
}()

func ar(_ n: Int) -> String {
    arabicFormatter.string(from: NSNumber(value: n)) ?? "\(n)"
}

struct RootView: View {
    var body: some View {
        TabView {
            CalcView()
                .tabItem { Label("الحساب", systemImage: "function") }
            NumberView()
                .tabItem { Label("بحث بالرقم", systemImage: "number") }
            CombosView()
                .tabItem { Label("جمل", systemImage: "text.word.spacing") }
            QuranView()
                .tabItem { Label("القرآن", systemImage: "book") }
            MyWordsView()
                .tabItem { Label("كلماتي", systemImage: "text.badge.plus") }
        }
    }
}

// MARK: - حساب كلمة

struct CalcView: View {
    @EnvironmentObject var store: WordStore
    @AppStorage("ta400") private var ta400 = false
    @State private var text = "محمد"

    var body: some View {
        NavigationStack {
            List {
                Section {
                    TextField("اكتب كلمة أو اسم", text: $text)
                        .font(.title2)
                        .autocorrectionDisabled()
                        .submitLabel(.search)
                    Toggle("التاء المربوطة (ة) = ٤٠٠", isOn: $ta400)
                }
                let value = Abjad.value(text, ta400: ta400)
                Section {
                    VStack(spacing: 14) {
                        Text(ar(value))
                            .font(.system(size: 72, weight: .bold, design: .rounded))
                            .foregroundStyle(Theme.gold)
                            .contentTransition(.numericText())
                        LetterChips(letters: Abjad.letters(text, ta400: ta400))
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                }
                MatchSections(value: value, exclude: text, ta400: ta400)
            }
            .navigationTitle("الأبجد الكبير")
            .scrollDismissesKeyboard(.immediately)
        }
    }
}

struct LetterChips: View {
    let letters: [Abjad.Letter]

    var body: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 54), spacing: 8)], spacing: 8) {
            ForEach(letters) { l in
                VStack(spacing: 2) {
                    Text(l.letter).font(.title2.bold())
                    Text(ar(l.value)).font(.caption).foregroundStyle(Theme.gold)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 6)
                .background(Theme.deep, in: RoundedRectangle(cornerRadius: 10))
            }
        }
    }
}

// MARK: - جدول المشابهات (مشترك بين الحساب والبحث بالرقم)

struct MatchSections: View {
    @EnvironmentObject var store: WordStore
    let value: Int
    var exclude: String = ""
    let ta400: Bool

    var body: some View {
        if !store.ready {
            Section {
                HStack(spacing: 12) {
                    ProgressView()
                    Text("جاري تحميل القاموس…")
                }
            }
        } else if value > 0 {
            let target = exclude.trimmingCharacters(in: .whitespaces)
            let same = store.words(for: value, ta400: ta400).filter { $0 != target }
            if same.isEmpty {
                Section {
                    Text("ماكو كلمة بالقاموس عددها \(ar(value)). هاي أقرب الأعداد:")
                        .foregroundStyle(.secondary)
                }
                ForEach(store.nearest(to: value, ta400: ta400), id: \.self) { v in
                    Section {
                        WordRows(words: store.words(for: v, ta400: ta400), value: v)
                    } header: {
                        Text("العدد \(ar(v)) (\(v > value ? "+" : "")\(ar(v - value)))")
                    }
                }
            } else {
                Section {
                    WordRows(words: same, value: value)
                } header: {
                    Text("الكلمات المشابهة: \(ar(same.count)) كلمة")
                        .font(.headline)
                        .foregroundStyle(Theme.gold)
                }
            }
        }
    }
}

struct WordRows: View {
    let words: [String]
    let value: Int

    var body: some View {
        ForEach(Array(words.enumerated()), id: \.offset) { i, w in
            HStack {
                Text(ar(i + 1))
                    .foregroundStyle(.secondary)
                    .frame(minWidth: 40, alignment: .leading)
                Text(w).font(.title3)
                Spacer()
                Text(ar(value)).foregroundStyle(Theme.gold)
            }
            .contextMenu {
                Button {
                    UIPasteboard.general.string = w
                } label: {
                    Label("نسخ", systemImage: "doc.on.doc")
                }
            }
        }
    }
}

// MARK: - البحث بالرقم

struct NumberView: View {
    @EnvironmentObject var store: WordStore
    @AppStorage("ta400") private var ta400 = false
    @State private var text = "92"

    var body: some View {
        NavigationStack {
            List {
                Section {
                    TextField("اكتب الرقم", text: $text)
                        .keyboardType(.numberPad)
                        .font(.title2)
                    Toggle("التاء المربوطة (ة) = ٤٠٠", isOn: $ta400)
                } footer: {
                    Text("يطلعلك كل الكلمات اللي مجموعها بالأبجد الكبير يساوي هذا الرقم.")
                }
                if let n = Abjad.parseNumber(text), n > 0 {
                    MatchSections(value: n, ta400: ta400)
                }
            }
            .navigationTitle("بحث بالرقم")
            .scrollDismissesKeyboard(.immediately)
        }
    }
}

// MARK: - كلماتي

struct MyWordsView: View {
    @EnvironmentObject var store: WordStore
    @State private var input = ""
    @State private var message = ""

    var body: some View {
        NavigationStack {
            List {
                Section {
                    TextField("اكتب كلمة، أو الصق قائمة (كل كلمة بسطر)", text: $input, axis: .vertical)
                        .lineLimit(1...8)
                    Button("إضافة للقاموس") {
                        let n = store.add(input)
                        message = n > 0 ? "انضافت \(ar(n)) كلمة" : "ماكو كلمات جديدة"
                        if n > 0 { input = "" }
                    }
                    .disabled(input.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                } footer: {
                    Text(message.isEmpty ? "القاموس بيه \(ar(store.count)) كلمة." : message)
                }
                Section("كلماتي (\(ar(store.userWords.count)))") {
                    ForEach(store.userWords, id: \.self) { w in
                        HStack {
                            Text(w)
                            Spacer()
                            Text(ar(Abjad.value(w, ta400: false))).foregroundStyle(Theme.gold)
                        }
                    }
                    .onDelete { store.remove(at: $0) }
                }
            }
            .navigationTitle("كلماتي")
        }
    }
}
