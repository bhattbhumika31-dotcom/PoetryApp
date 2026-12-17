import SwiftUI

@MainActor
final class ExploreStore: ObservableObject {
    @Published var posts: [String: Post] = [:]
    @Published var order: [String] = []
    @Published var feed: [String] = []
    @Published var liked: Set<String> = []
    @Published var saved: [String] = ["rain", "boats"]
    @Published var following: Set<String> = ["AM"]
    @Published var genre = "All"
    @Published var profiles: [String: PoetProfile] = [:]
    @Published var meBg = 0
    @Published var addedComments: [String: Int] = [:]

    static let genres = ["All", "Love", "Nature", "Emotion"]
    static let avc: [String: [String]] = [
        "AM": ["#F4A261", "#E76F51"], "NR": ["#7B9CFF", "#9A6BD6"], "ZK": ["#F28B9B", "#C06C84"],
        "KB": ["#F2C14E", "#E07A5F"], "MP": ["#4FB3A9", "#2C7A91"], "A": ["#D38CD6", "#6FA8DC"], "me": ["#D38CD6", "#6FA8DC"]]
    static let meBackgrounds: [[String]] = [["#D38CD6", "#6FA8DC"], ["#F4A261", "#E76F51"], ["#7FC8A9", "#2C7A91"], ["#F2C14E", "#E07A5F"], ["#F28B9B", "#9A6BD6"], ["#A3B1C6", "#56617A"]]
    static let topics = ["Rain", "Tea", "Quiet streets", "Hills", "Nature", "Love", "Memory", "Home", "Night", "Monsoon"]
    static let langs = ["English", "Hindi", "Hinglish", "Urdu", "Garhwali"]

    init() {
        guard let s = Bundled.load("explore_data", as: ExploreSeed.self) else { return }
        for p in s.posts { posts[p.id] = p }
        order = s.posts.map(\.id)
        feed = s.feed
        var pr: [String: PoetProfile] = [
            "me": PoetProfile(key: "me", name: "Ambika Bisht", handle: "@ambikabisht", bio: "Poet · writes about rain, tea and quiet streets.", followers: "100", following: "100", loc: "Dehradun", own: true, posts: ["tea", "street"], saved: [], topics: ["Rain", "Tea", "Quiet streets"], langs: ["English", "Hindi"]),
            "AM": PoetProfile(key: "AM", name: "Aarav Mehta", handle: "@aaravmehta", bio: "Doha · poems of rain, tin roofs and sleepless nights.", followers: "1.2K", following: "210", loc: "Doha", own: false, posts: ["rain", "lull", "train"]),
            "NR": PoetProfile(key: "NR", name: "Naina Rao", handle: "@nainarao", bio: "Free verse · monsoon, memory and small paper things.", followers: "3.4K", following: "180", loc: "Mumbai", own: false, posts: ["boats", "pave", "names"]),
            "ZK": PoetProfile(key: "ZK", name: "Zoya Khan", handle: "@zoyakhan", bio: "Lakes, letters and the long quiet of winter.", followers: "2.1K", following: "312", loc: "Srinagar", own: false, posts: ["twowin", "frost", "brave"]),
            "KB": PoetProfile(key: "KB", name: "Kabir Sethi", handle: "@kabirsethi", bio: "Old radios, stairwells and Jaipur afternoons.", followers: "980", following: "140", loc: "Jaipur", own: false, posts: ["halfsong", "neem"]),
            "MP": PoetProfile(key: "MP", name: "Meera Pillai", handle: "@meerapillai", bio: "The sea, the people who wait for it, and goodbyes.", followers: "1.6K", following: "260", loc: "Kochi", own: false, posts: ["salt", "unsaid"]),
        ]
        for k in pr.keys {
            for id in order where posts[id]?.i == k && !(pr[k]!.posts.contains(id)) { pr[k]!.posts.append(id) }
        }
        profiles = pr
    }

    var me: PoetProfile { profiles["me"]! }
    func post(_ id: String) -> Post? { posts[id] }
    func pool(_ g: String) -> [Post] { feed.compactMap { posts[$0] }.filter { g == "All" || $0.g == g } }
    func likes(_ p: Post) -> Int { p.likes + (liked.contains(p.id) ? 1 : 0) }
    func isSaved(_ id: String) -> Bool { saved.contains(id) }

    func toggleLike(_ id: String) { if liked.contains(id) { liked.remove(id) } else { liked.insert(id); Haptic.soft() } }
    func toggleSave(_ id: String) { if let i = saved.firstIndex(of: id) { saved.remove(at: i) } else { saved.insert(id, at: 0); Haptic.soft() } }
    func toggleFollow(_ k: String) { if following.contains(k) { following.remove(k) } else { following.insert(k) } }
    func addComment(_ id: String, _ text: String) {
        let t = text.trimmingCharacters(in: .whitespaces)
        guard !t.isEmpty, posts[id] != nil else { return }
        posts[id]!.cms.append(Comment(i: "A", n: "You", t: t, ago: "now", likes: 0))
        addedComments[id, default: 0] += 1
    }
    func picks() -> [(Post, String)] {
        let pl = pool(genre)
        func score(_ d: Post) -> Double {
            (saved.contains(d.id) ? -5 : 0) + (saved.contains { posts[$0]?.i == d.i } ? 3 : 0) + (following.contains(d.i) ? 2 : 0) + Double(d.likes) / 1000
        }
        let ranked = pl.sorted { score($0) > score($1) }
        var seen = Set<String>(), first: [Post] = [], rest: [Post] = []
        for d in ranked { if seen.contains(d.i) { rest.append(d) } else { first.append(d) }; seen.insert(d.i) }
        var used = Set<String>()
        return (first + rest).prefix(6).map { d in (d, why(d, &used)) }
    }
    private func why(_ d: Post, _ used: inout Set<String>) -> String {
        func ok(_ r: String) -> Bool { if used.contains(r) { return false }; used.insert(r); return true }
        if let sv = saved.compactMap({ posts[$0] }).first(where: { $0.i == d.i && $0.id != d.id }), ok("sv" + d.i) { return "Like " + sv.title }
        if following.contains(d.i), ok("fw" + d.i) { return "You follow " + d.firstName }
        if d.likes > 1000, ok("lv" + d.g) { return "Loved in " + d.g }
        if ok("nv" + d.i) { return "New voice · " + d.loc }
        return "More from " + d.firstName
    }

    static func short(_ n: Int) -> String {
        if n >= 1000 {
            let v = Double(n) / 1000
            let s = String(format: "%.1f", v)
            return (s.hasSuffix(".0") ? String(s.dropLast(2)) : s) + "K"
        }
        return String(n)
    }
    static func grouped(_ n: Int) -> String {
        let f = NumberFormatter(); f.numberStyle = .decimal; f.locale = Locale(identifier: "en_US")
        return f.string(from: NSNumber(value: n)) ?? String(n)
    }
}
