import SwiftUI

struct Badge: Identifiable {
    let id: String
    let name: String
    let detail: String
    let icon: String
    let g: [String]
    let unit: String
    let progress: @MainActor (LearnStore) -> (Int, Int)
    let cta: LearnRoute?
}

enum LearnRoute: Hashable {
    case skill(String)
    case game(String, fromHome: Bool)
}

@MainActor
final class LearnStore: ObservableObject {
    @Published var streak = 3
    @Published var cleared: [String: Int] = [:]
    @Published var correct = 0
    @Published var words = 0
    @Published var perfect = 0
    let best = 9
    let skillOrder = ["word", "form", "dev", "rhy"]
    var skills: [String: LearnSkill] = [:]
    var games: [String: LearnGame] = [:]
    static let skillArt = ["word": "learn_word", "form": "learn_form", "dev": "learn_dev", "rhy": "learn_rhy", "hero": "learn_hero"]
    static let skillIcon = ["word": "textformat.alt", "form": "doc.text", "dev": "sparkles", "rhy": "waveform.path"]
    static let skillTint: [String: [String]] = ["word": ["#3B2030", "#94566A"], "form": ["#2A2340", "#A8624F"], "dev": ["#0B1224", "#2C4168"], "rhy": ["#1C3326", "#4A7350"]]

    init() {
        if let s = Bundled.load("learn_data", as: LearnSeed.self) { skills = s.SKILLS; games = s.GAMES }
        for k in games.keys { cleared[k] = 0 }
    }

    func skillDone(_ k: String) -> Int { (skills[k]?.games ?? []).reduce(0) { $0 + (cleared[$1] ?? 0) } }
    var sumLevels: Int { cleared.values.reduce(0, +) }

    lazy var badges: [Badge] = [
        Badge(id: "kindling", name: "Kindling", detail: "Practise three days in a row.", icon: "flame.fill", g: ["#FFB347", "#E8541E"], unit: "days", progress: { ($0.streak, 3) }, cta: nil),
        Badge(id: "thread", name: "First Thread", detail: "Finish a Word Association thread: five words, each one leading to the next.", icon: "point.3.connected.trianglepath.dotted", g: ["#D48A6E", "#7E3A30"], unit: "thread", progress: { ($0.cleared["assoc"] ?? 0, 1) }, cta: .game("assoc", fromHome: true)),
        Badge(id: "rhyme", name: "Rhyme Catcher", detail: "Clear a level in Rhythm & Rhyme by hearing which words truly rhyme.", icon: "waveform.path", g: ["#7DC39A", "#2B6650"], unit: "level", progress: { ($0.skillDone("rhy"), 1) }, cta: .skill("rhy")),
        Badge(id: "form", name: "Form Finder", detail: "Clear a Form Library level: tell a haiku from a ghazal from a sonnet.", icon: "doc.text", g: ["#E3C06A", "#85611C"], unit: "level", progress: { ($0.skillDone("form"), 1) }, cta: .skill("form")),
        Badge(id: "device", name: "Metaphor Maker", detail: "Clear a Device Studio level by spotting metaphor, simile and more.", icon: "sparkles", g: ["#A58BD6", "#3A2C66"], unit: "level", progress: { ($0.skillDone("dev"), 1) }, cta: .skill("dev")),
        Badge(id: "hoard", name: "Word Hoarder", detail: "Gather 25 words in your association threads.", icon: "archivebox", g: ["#E6A77E", "#9E4C42"], unit: "words", progress: { ($0.words, 25) }, cta: .game("assoc", fromHome: true)),
        Badge(id: "ear", name: "Sharp Ear", detail: "Answer 15 poetry questions correctly.", icon: "ear", g: ["#F2C46B", "#B9741F"], unit: "answers", progress: { ($0.correct, 15) }, cta: .skill("word")),
        Badge(id: "perfect", name: "Perfect Verse", detail: "Get every answer right in a single level.", icon: "star.fill", g: ["#FFD86B", "#D9902A"], unit: "level", progress: { ($0.perfect, 1) }, cta: .skill("word")),
        Badge(id: "steady", name: "Steady Pen", detail: "Keep your streak going for seven days.", icon: "pencil", g: ["#C9956B", "#6B3E22"], unit: "days", progress: { ($0.streak, 7) }, cta: nil),
        Badge(id: "bloom", name: "Full Bloom", detail: "Finish all six levels of one skill.", icon: "camera.macro", g: ["#F2A7B5", "#B04E6A"], unit: "levels", progress: { s in (s.skillOrder.map { s.skillDone($0) }.max() ?? 0, 6) }, cta: .skill("word")),
        Badge(id: "moon", name: "Moon Month", detail: "Show up for poetry 30 days in a row.", icon: "moon.fill", g: ["#8FA6E0", "#2A3566"], unit: "days", progress: { ($0.streak, 30) }, cta: nil),
        Badge(id: "smith", name: "Wordsmith", detail: "Clear all 24 levels across the four skills.", icon: "pencil.and.scribble", g: ["#5E4636", "#1F140D"], unit: "levels", progress: { ($0.sumLevels, 24) }, cta: nil),
    ]
    func earned(_ b: Badge) -> Bool { let (c, g) = b.progress(self); return c >= g }
    var badgeCount: Int { badges.filter { earned($0) }.count }
}
