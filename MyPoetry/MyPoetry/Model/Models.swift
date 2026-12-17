import Foundation

struct InstantBlock: Codable, Hashable, Identifiable {
    var id = UUID()
    var t: String
    var v: String
    var sec: Double = 0
    var file: String? = nil

    enum CodingKeys: String, CodingKey { case t, v, sec, file }
    init(t: String, v: String, sec: Double = 0, file: String? = nil) { self.t = t; self.v = v; self.sec = sec; self.file = file }
    init(from d: Decoder) throws {
        let c = try d.container(keyedBy: CodingKeys.self)
        t = try c.decode(String.self, forKey: .t)
        v = (try? c.decode(String.self, forKey: .v)) ?? ""
        sec = (try? c.decode(Double.self, forKey: .sec)) ?? 0
        file = try? c.decode(String.self, forKey: .file)
    }
}

struct Poem: Codable, Identifiable, Hashable {
    var id: String
    var title: String
    var lines: String
    var tag: String
    var cols: [String]
    var done: Bool
    var top: Bool
    var instant: Bool
    var work: Int?
    var finalId: Int?
    var blocks: [InstantBlock]
    var ts: Date
    var born: Date?

    var displayTitle: String { title.isEmpty ? "Untitled" : title }
    var collectionTag: String? {
        (!tag.isEmpty && !Store.systemCollections.contains(tag) && tag != "Poem" && tag != "Posted") ? tag : nil
    }
}

struct Draft: Codable, Identifiable, Hashable {
    var id: Int
    var work: Int
    var v: Int
    var title: String
    var text: String
    var ts: Date
}

struct CollectionMeta: Codable, Hashable {
    var d: String?
    var t: Int?
    var art: String?
}

struct MyWord: Codable, Identifiable, Hashable {
    var id: String
    var t: String
    var note: String
    var ts: Date
}

struct SeedApp: Decodable {
    struct P: Decodable {
        let id: String; let title: String; let agoH: Double; let lines: String; let tag: String
        let cols: [String]; let done: Bool; let top: Bool; let instant: Bool
        let work: Int?; let finalId: Int?; let blocks: [InstantBlock]
    }
    struct D: Decodable { let id: Int; let work: Int; let v: Int; let title: String; let text: String; let agoH: Double }
    let poems: [P]
    let drafts: [D]
    let collections: [String]
    let colMeta: [String: CollectionMeta]
    let tones: [[String]]
}

struct Comment: Codable, Hashable, Identifiable {
    var id = UUID()
    let i: String
    let n: String
    let t: String
    let ago: String
    let likes: Int
    enum CodingKeys: String, CodingKey { case i, n, t, ago, likes }
    init(i: String, n: String, t: String, ago: String, likes: Int) { self.i = i; self.n = n; self.t = t; self.ago = ago; self.likes = likes }
}

struct Post: Codable, Identifiable, Hashable {
    let id: String
    let sc: String
    let pot: Int
    let i: String
    let n: String
    let loc: String
    let title: String
    let lines: [String]
    let likes: Int
    let cm: Int
    let read: String
    let cap: String
    let tags: String
    let time: String
    var cms: [Comment]
    let g: String

    var sceneImage: String { "scene_\(sc)" }
    var firstName: String { n.components(separatedBy: " ").first ?? n }
}

struct ExploreSeed: Decodable {
    let posts: [Post]
    let feed: [String]
    let avc: [String: [String]]
}

struct PoetProfile: Hashable {
    let key: String
    var name: String
    var handle: String
    var bio: String
    var followers: String
    var following: String
    var loc: String
    var own: Bool
    var posts: [String]
    var saved: [String] = []
    var topics: [String] = []
    var langs: [String] = []
}

struct LearnSkill: Decodable, Hashable {
    let name: String
    let sub: String
    let desc: String
    let cls: String
    let games: [String]
}

struct LearnQuestion: Decodable, Hashable {
    let q: String
    let ctx: String?
    let o: [String]
    let why: String
}

struct LearnGame: Decodable, Hashable {
    let name: String
    let skill: String
    let blurb: String
    let ask: String?
    let type: String?
    let qs: [LearnQuestion]?
}

struct LearnSeed: Decodable {
    let SKILLS: [String: LearnSkill]
    let GAMES: [String: LearnGame]
}

struct CardTemplate: Decodable, Hashable, Identifiable {
    var id: String { n }
    let n: String
    let cat: String
    let scene: String?
    let a: String?
    let b: String?
    let fg: String
    let art: String?
    let image: String?
}

enum Bundled {
    static func load<T: Decodable>(_ name: String, as type: T.Type) -> T? {
        guard let url = Bundle.main.url(forResource: name, withExtension: "json"),
              let data = try? Data(contentsOf: url) else { return nil }
        do { return try JSONDecoder().decode(T.self, from: data) }
        catch { print("Seed decode failed for \(name):", error); return nil }
    }
}
