import SwiftUI
@MainActor
final class Store: ObservableObject {
    nonisolated static let systemCollections = ["All", "Instant", "Notebook"]

    @Published var poems: [Poem] = [] { didSet { scheduleSave() } }
    @Published var drafts: [Draft] = [] { didSet { scheduleSave() } }
    @Published var collections: [String] = [] { didSet { scheduleSave() } }
    @Published var colMeta: [String: CollectionMeta] = [:] { didSet { scheduleSave() } }
    @Published var myWords: [MyWord] = [] { didSet { scheduleSave() } }
    @Published var themeID: String = "paper" { didSet { UserDefaults.standard.set(themeID, forKey: "mp-theme") } }
    @Published var author: String = "Ambika Bisht"
    @Published var firstName: String = "Ambika"

    var tones: [[String]] = []
    private var draftSeq = 0
    private var workSeq = 0
    private var saveTask: Task<Void, Never>?
    private var loading = true

    var theme: AppTheme { AppTheme.named(themeID) }

    init() {
        themeID = UserDefaults.standard.string(forKey: "mp-theme") ?? "paper"
        if !loadSaved() { loadSeed() }
        draftSeq = drafts.map(\.id).max() ?? 0
        workSeq = max(poems.compactMap(\.work).max() ?? 0, drafts.map(\.work).max() ?? 0)
        if tones.isEmpty, let s = Bundled.load("app_data", as: SeedApp.self) { tones = s.tones }
        loading = false
    }

    private struct Saved: Codable {
        var poems: [Poem]; var drafts: [Draft]; var collections: [String]
        var colMeta: [String: CollectionMeta]; var myWords: [MyWord]; var tones: [[String]]
    }
    private var saveURL: URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("mypoetry-state.json")
    }
    private func loadSaved() -> Bool {
        guard let data = try? Data(contentsOf: saveURL),
              let s = try? JSONDecoder().decode(Saved.self, from: data) else { return false }
        poems = s.poems; drafts = s.drafts; collections = s.collections; colMeta = s.colMeta; myWords = s.myWords; tones = s.tones
        return true
    }
    private func loadSeed() {
        guard let s = Bundled.load("app_data", as: SeedApp.self) else { return }
        let now = Date()
        poems = s.poems.map { p in
            var blocks = p.blocks
            // seeded photos were exported as images named instant_<Title>_<n>
            var k = 0
            let key = p.title.filter { $0.isLetter || $0.isNumber }
            for i in blocks.indices where blocks[i].t == "photo" { k += 1; blocks[i].v = "instant_\(key)_\(k)" }
            return Poem(id: p.id, title: p.title, lines: p.lines, tag: p.tag, cols: p.cols, done: p.done, top: p.top,
                        instant: p.instant, work: p.work, finalId: p.finalId, blocks: blocks,
                        ts: now.addingTimeInterval(-p.agoH * 3600), born: nil)
        }
        drafts = s.drafts.map { Draft(id: $0.id, work: $0.work, v: $0.v, title: $0.title, text: $0.text, ts: now.addingTimeInterval(-$0.agoH * 3600)) }
        collections = s.collections
        colMeta = s.colMeta
        tones = s.tones
    }
    private func scheduleSave() {
        guard !loading else { return }
        saveTask?.cancel()
        saveTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 400_000_000)
            guard let self, !Task.isCancelled else { return }
            let s = Saved(poems: poems, drafts: drafts, collections: collections, colMeta: colMeta, myWords: myWords, tones: tones)
            if let data = try? JSONEncoder().encode(s) { try? data.write(to: saveURL, options: .atomic) }
        }
    }
    func resetToSample() {
        try? FileManager.default.removeItem(at: saveURL)
        loading = true; loadSeed(); loading = false
    }

    func index(of id: String) -> Int? { poems.firstIndex { $0.id == id } }
    func poem(_ id: String) -> Poem? { poems.first { $0.id == id } }

    func versions(_ work: Int?) -> [Draft] {
        guard let work else { return [] }
        return drafts.filter { $0.work == work }.sorted { $0.v < $1.v }
    }
    func lastEdited(_ p: Poem) -> Date { versions(p.work).last?.ts ?? p.ts }
    func finalOf(_ p: Poem) -> Draft? {
        let l = versions(p.work)
        if let f = p.finalId, let d = l.first(where: { $0.id == f }) { return d }
        return l.last
    }
    func versionLabel(_ d: Draft) -> String {
        let l = versions(d.work)
        if let pp = poems.first(where: { $0.work == d.work }), pp.done, finalOf(pp)?.id == d.id { return "Final" }
        if l.last?.id == d.id && l.count > 1 { return "Latest" }
        return d.v == 1 ? "Original" : "Draft \(d.v)"
    }
    func createdAt(_ p: Poem) -> Date { p.born ?? versions(p.work).first?.ts ?? p.ts }
    var recents: [Poem] { poems.filter { !$0.instant }.sorted { lastEdited($0) > lastEdited($1) } }
    var instants: [Poem] { poems.filter(\.instant).sorted { $0.ts > $1.ts } }
    var userCollections: [String] { collections.filter { !Store.systemCollections.contains($0) } }
    func count(in c: String) -> Int { c == "Instant" ? instants.count : poems.filter { !$0.instant && $0.cols.contains(c) }.count }
    func poemsIn(_ c: String) -> [Poem] {
        poems.filter { !$0.instant && $0.cols.contains(c) }
            .sorted { ($0.top ? 1 : 0, lastEdited($0)) > ($1.top ? 1 : 0, lastEdited($1)) }
    }
    func bookPages(_ c: String) -> (finished: [Poem], drafts: [Poem]) {
        let all = poems.filter { !$0.instant && $0.cols.contains(c) }
        let byAge: (Poem, Poem) -> Bool = { self.createdAt($0) < self.createdAt($1) }
        return (all.filter(\.done).sorted(by: byAge), all.filter { !$0.done }.sorted(by: byAge))
    }
    func matches(_ p: Poem, _ q: String) -> Bool {
        (p.title + " " + p.lines + " " + p.tag + " " + p.cols.joined(separator: " ")).lowercased().contains(q.lowercased())
    }

    func artOf(_ c: String) -> String {
        if let a = colMeta[c]?.art { return a }
        let list = ["feather", "leaf", "moon", "rose", "ripple", "letter", "mountain"]
        return list[c.unicodeScalars.reduce(0) { $0 + Int($1.value) } % list.count]
    }
    func toneOf(_ c: String) -> (bg: Color, ink: Color, foil: Color) {
        let t = tones.isEmpty ? [["#76513E", "#FFFDF9", "#E9CF98"]] : tones
        let i = colMeta[c]?.t ?? (c.unicodeScalars.reduce(0) { $0 + Int($1.value) } % t.count)
        let row = t[min(i, t.count - 1)]
        return (Color(hex: row[0]), Color(hex: row[1]), Color(hex: row[2]))
    }
    static let colScene = ["Love": "rose", "Night": "night", "Nature": "leaf", "Reflections": "sea", "Memories": "dusk", "Travel": "dusk"]
    func sceneFor(_ c: String) -> String {
        if let k = Store.colScene[c] { return "scene_\(k)" }
        let list = ["rose", "dusk", "sea", "night", "leaf", "boats", "rain"]
        return "scene_" + list[c.unicodeScalars.reduce(0) { $0 + Int($1.value) } % list.count]
    }
    struct Pop { let c: Color; let t: Color }
    static let pops: [String: Pop] = [
        "rose": Pop(c: Color(hex: "#C2405E"), t: Color(hex: "#FBE3E8")),
        "moon": Pop(c: Color(hex: "#4B4F9A"), t: Color(hex: "#E4E5F8")),
        "leaf": Pop(c: Color(hex: "#3F8A57"), t: Color(hex: "#E0F2E4")),
        "ripple": Pop(c: Color(hex: "#2F7FA6"), t: Color(hex: "#DCEFF8")),
        "letter": Pop(c: Color(hex: "#B5772C"), t: Color(hex: "#F9EAD3")),
        "mountain": Pop(c: Color(hex: "#7A55B0"), t: Color(hex: "#ECE2F8")),
        "feather": Pop(c: Color(hex: "#B5573A"), t: Color(hex: "#FAE2D8")),
        "instant": Pop(c: Color(hex: "#C8751F"), t: Color(hex: "#FCEBD6")),
    ]
    func popOf(_ c: String) -> Pop { c == "Instant" ? Store.pops["instant"]! : (Store.pops[artOf(c)] ?? Store.pops["feather"]!) }
    func tileIcon(_ c: String) -> String { c == "Instant" ? "tile_instant" : "tile_" + artOf(c) }
    func sceneKey(_ p: Poem) -> String {
        let w = (p.title + " " + p.lines).lowercased()
        func has(_ words: [String]) -> Bool { words.contains { w.contains($0) } }
        if has(["moon", "night", "star", "midnight"]) { return "scene_night" }
        if has(["river", "sea", "wave", "tide", "shore"]) { return "scene_sea" }
        if has(["rain", "monsoon", "drizzle"]) { return "scene_rain" }
        if has(["rose", "love", "heart", "kiss"]) { return "scene_rose" }
        if has(["leaf", "tree", "forest", "deodar", "sal ", "garden", "orchard"]) { return "scene_leaf" }
        if has(["sunset", "dusk", "evening", "tea", "chai", "kitchen"]) { return "scene_dusk" }
        let map = ["rose": "rose", "moon": "night", "leaf": "leaf", "ripple": "sea", "letter": "dusk", "mountain": "boats", "feather": "dusk"]
        let art = p.collectionTag.map(artOf) ?? "feather"
        return "scene_" + (map[art] ?? "dusk")
    }

    func togglePin(_ id: String) { guard let i = index(of: id) else { return }; poems[i].top.toggle(); Haptic.tap() }
    func setDone(_ id: String, _ done: Bool, finalId: Int? = nil) {
        guard let i = index(of: id) else { return }
        poems[i].done = done
        if let finalId { poems[i].finalId = finalId; if let d = drafts.first(where: { $0.id == finalId }) { poems[i].lines = d.text; if !d.title.isEmpty { poems[i].title = d.title } } }
        else if done { poems[i].finalId = versions(poems[i].work).last?.id }
    }
    func deleteDrafts(_ ids: Set<Int>) { drafts.removeAll { ids.contains($0.id) } }
    func makeFinal(_ draftID: Int, of poemID: String) {
        guard let i = index(of: poemID), let d = drafts.first(where: { $0.id == draftID }) else { return }
        poems[i].finalId = draftID; poems[i].lines = d.text; if !d.title.isEmpty { poems[i].title = d.title }
    }

    func newCollection(_ name: String) -> Bool {
        let n = name.trimmingCharacters(in: .whitespaces)
        guard !n.isEmpty, !collections.contains(where: { $0.lowercased() == n.lowercased() }) else { return false }
        collections.append(n); return true
    }
    func renameCollection(_ old: String, to name: String) {
        let n = name.trimmingCharacters(in: .whitespaces)
        guard !n.isEmpty, old != n, let k = collections.firstIndex(of: old) else { return }
        collections[k] = n
        for i in poems.indices {
            poems[i].cols = poems[i].cols.map { $0 == old ? n : $0 }
            if poems[i].tag == old { poems[i].tag = n }
        }
        if let m = colMeta[old] { colMeta[n] = m; colMeta[old] = nil }
    }
    func deleteCollection(_ c: String) {
        collections.removeAll { $0 == c }
        for i in poems.indices {
            poems[i].cols.removeAll { $0 == c }
            if poems[i].tag == c { poems[i].tag = poems[i].cols.first { !Store.systemCollections.contains($0) } ?? "Poem" }
        }
        colMeta[c] = nil
    }
    func addToCollection(_ id: String, _ c: String) {
        guard let i = index(of: id) else { return }
        if !poems[i].cols.contains(c) { poems[i].cols.append(c) }
        if poems[i].collectionTag == nil { poems[i].tag = c }
    }
    @discardableResult
    func commit(poemID: String?, title: String, text: String) -> (poemID: String, version: Int)? {
        let t = title.trimmingCharacters(in: .whitespacesAndNewlines)
        let body = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !t.isEmpty || !body.isEmpty else { return nil }
        var pid = poemID
        if pid == nil {
            workSeq += 1
            let p = Poem(id: "u\(Int(Date().timeIntervalSince1970 * 1000))", title: t, lines: body, tag: "Poem", cols: [],
                         done: false, top: false, instant: false, work: workSeq, finalId: nil, blocks: [], ts: Date(), born: Date())
            poems.append(p); pid = p.id
        }
        guard let id = pid, let i = index(of: id) else { return nil }
        if poems[i].work == nil { workSeq += 1; poems[i].work = workSeq }
        let work = poems[i].work!
        var l = versions(work)
        if l.isEmpty {
            draftSeq += 1
            let base = Draft(id: draftSeq, work: work, v: 1, title: poems[i].title, text: poems[i].lines, ts: poems[i].ts)
            drafts.append(base); l = [base]
        }
        if l.contains(where: { $0.text.trimmingCharacters(in: .whitespacesAndNewlines) == body && $0.title == t }) {
            return nil
        }
        draftSeq += 1
        let v = (l.map(\.v).max() ?? 0) + 1
        let d = Draft(id: draftSeq, work: work, v: v, title: t, text: body, ts: Date())
        drafts.append(d)
        poems[i].lines = body; if !t.isEmpty { poems[i].title = t }; poems[i].ts = d.ts
        if poems[i].done { poems[i].finalId = d.id }
        return (id, v)
    }

    func addInstant(title: String, blocks: [InstantBlock]) {
        let body = blocks.filter { $0.t != "photo" && !$0.v.isEmpty }.map(\.v).joined(separator: "\n")
        let p = Poem(id: "i\(Int(Date().timeIntervalSince1970 * 1000))", title: title, lines: body.isEmpty ? "Photo or sketch" : body,
                     tag: "Instant", cols: ["Instant"], done: false, top: false, instant: true, work: nil, finalId: nil,
                     blocks: blocks, ts: Date(), born: nil)
        poems.append(p)
    }
    func updateInstant(_ id: String, title: String, blocks: [InstantBlock]) {
        guard let i = index(of: id) else { return }
        poems[i].title = title; poems[i].blocks = blocks
        let body = blocks.filter { $0.t != "photo" && !$0.v.isEmpty }.map(\.v).joined(separator: "\n")
        poems[i].lines = body.isEmpty ? "Photo or sketch" : body
    }
    func deletePoem(_ id: String) {
        guard let p = poem(id) else { return }
        if let w = p.work { drafts.removeAll { $0.work == w } }
        poems.removeAll { $0.id == id }
    }
    func addMyWord(_ t: String, note: String) -> Bool {
        let s = t.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !s.isEmpty else { return false }
        myWords.insert(MyWord(id: "w\(Int(Date().timeIntervalSince1970 * 1000))", t: s, note: note.trimmingCharacters(in: .whitespacesAndNewlines), ts: Date()), at: 0)
        return true
    }
}

enum TimeText {
    static func rel(_ d: Date) -> String {
        let now = Date(), cal = Calendar.current
        if now.timeIntervalSince(d) < 60 { return "Just now" }
        let s0 = cal.startOfDay(for: now)
        let f = DateFormatter(); f.locale = Locale(identifier: "en_US")
        if d >= s0 { f.dateFormat = "h:mm a"; return f.string(from: d) }
        if d >= s0.addingTimeInterval(-86400) { return "Yesterday" }
        if d >= s0.addingTimeInterval(-6 * 86400) { f.dateFormat = "EEEE"; return f.string(from: d) }
        f.locale = Locale(identifier: "en_GB")
        f.dateFormat = cal.component(.year, from: d) == cal.component(.year, from: now) ? "d MMMM" : "d MMMM yyyy"
        return f.string(from: d)
    }
    static func short(_ d: Date) -> String {
        let f = DateFormatter(); f.locale = Locale(identifier: "en_GB"); f.dateFormat = "dd MMM"
        return f.string(from: d)
    }
    static func dayMonth(_ d: Date) -> String {
        let f = DateFormatter(); f.locale = Locale(identifier: "en_GB"); f.dateFormat = "d MMM"
        return f.string(from: d)
    }
    static func editorDate(_ d: Date = Date()) -> String {
        let f = DateFormatter(); f.locale = Locale(identifier: "en_GB"); f.dateFormat = "d MMMM yyyy"
        let t = DateFormatter(); t.locale = Locale(identifier: "en_US"); t.dateFormat = "h:mm a"
        return f.string(from: d) + " at " + t.string(from: d)
    }
    static func instantDate(_ d: Date = Date()) -> String {
        let f = DateFormatter(); f.locale = Locale(identifier: "en_GB"); f.dateFormat = "EEEE d MMMM · h:mm a"
        return f.string(from: d).replacingOccurrences(of: "am", with: "AM").replacingOccurrences(of: "pm", with: "PM")
    }
    static func agoShort(_ d: Date) -> String {
        let m = Int(Date().timeIntervalSince(d) / 60)
        if m < 1 { return "Just now" }
        if m < 60 { return "\(m)m ago" }
        let h = m / 60; if h < 24 { return "\(h) h ago" }
        return "\(h / 24)d ago"
    }
    static var greeting: String {
        let h = Calendar.current.component(.hour, from: Date())
        return h < 12 ? "Good morning" : h < 17 ? "Good afternoon" : "Good evening"
    }
}
