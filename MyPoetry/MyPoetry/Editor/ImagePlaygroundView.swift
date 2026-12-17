import SwiftUI
struct ImagePlaygroundView: View {
    let poemText: String
    let onCancel: () -> Void
    let onDone: (_ image: String, _ fg: String, _ style: String) -> Void

    @Environment(\.theme) var theme
    @State private var style = "illustration"
    @State private var chosen: [String] = []
    @State private var described = ""
    @State private var input = ""
    @State private var cat = "things"
    @State private var results: [Result] = []
    @State private var cur = 0
    @State private var batch = 0
    @State private var busy = false
    @State private var poemIdeas: [String] = []
    @State private var templates: [CardTemplate] = Bundled.load("templates", as: [CardTemplate].self) ?? []
    @FocusState private var focus: Bool

    struct Result: Equatable { let image: String; let fg: String }
    struct Idea { let id: String; let cat: String; let label: String; let arts: [String]; let words: [String]; let icon: String }

    static let ideas: [Idea] = [
        Idea(id: "rain", cat: "things", label: "Rain", arts: ["monsoon"], words: ["rain", "barish", "baarish", "monsoon", "barsaat", "drizzle", "storm", "बारिश", "बरसात"], icon: "cloud.rain"),
        Idea(id: "moon", cat: "things", label: "Moon", arts: ["moonrise", "crescent"], words: ["moon", "chand", "chaand", "chandni", "moonlight", "चाँद", "चांद", "चाँदनी"], icon: "moon"),
        Idea(id: "stars", cat: "things", label: "Stars", arts: ["starfield", "milky"], words: ["star", "stars", "taare", "tare", "sitare", "sitaare", "galaxy", "तारे", "सितारे"], icon: "sparkles"),
        Idea(id: "night", cat: "moods", label: "Night", arts: ["crescent", "starfield", "aurora"], words: ["night", "raat", "raatein", "रात"], icon: "moon.stars"),
        Idea(id: "sea", cat: "places", label: "Sea", arts: ["waves", "moonrise"], words: ["sea", "ocean", "samundar", "samandar", "beach", "waves", "lehre", "lehren", "river", "nadi", "dariya", "समंदर", "लहरें", "नदी"], icon: "water.waves"),
        Idea(id: "flowers", cat: "things", label: "Flowers", arts: ["petals", "branch"], words: ["flower", "flowers", "phool", "rose", "gulab", "petal", "petals", "फूल", "गुलाब"], icon: "camera.macro"),
        Idea(id: "love", cat: "moods", label: "Love", arts: ["petals", "branch", "twilight"], words: ["love", "pyaar", "pyar", "ishq", "mohabbat", "dil", "heart", "प्यार", "इश्क", "दिल", "मोहब्बत"], icon: "heart"),
        Idea(id: "mountains", cat: "places", label: "Mountains", arts: ["hills", "deodar"], words: ["mountain", "mountains", "pahad", "pahaad", "hills", "pahadi", "himalaya", "पहाड़"], icon: "mountain.2"),
        Idea(id: "forest", cat: "places", label: "Forest", arts: ["deodar", "fern", "leaves"], words: ["forest", "tree", "trees", "jungle", "pine", "deodar", "ped", "पेड़", "जंगल"], icon: "tree"),
        Idea(id: "sunset", cat: "things", label: "Sunset", arts: ["hills", "twilight"], words: ["sunset", "shaam", "sham", "dusk", "evening", "dhoop", "sunrise", "subah", "dawn", "morning", "शाम", "सुबह", "धूप"], icon: "sunset"),
        Idea(id: "sky", cat: "places", label: "Sky", arts: ["clouds", "kites"], words: ["sky", "cloud", "clouds", "badal", "baadal", "aasmaan", "asmaan", "बादल", "आसमान"], icon: "cloud"),
        Idea(id: "desert", cat: "places", label: "Desert", arts: ["dunes"], words: ["desert", "sand", "dune", "dunes", "registan", "रेगिस्तान"], icon: "sun.dust"),
        Idea(id: "chai", cat: "things", label: "Chai", arts: ["chai"], words: ["chai", "tea", "coffee", "cup", "चाय"], icon: "cup.and.saucer"),
        Idea(id: "diya", cat: "things", label: "Diya", arts: ["diya", "marigold"], words: ["diya", "diwali", "deepak", "lamp", "roshni", "दीया", "दिया", "दीवाली", "रोशनी"], icon: "flame"),
        Idea(id: "kites", cat: "things", label: "Kites", arts: ["kites"], words: ["kite", "kites", "patang", "पतंग"], icon: "diamond"),
        Idea(id: "lotus", cat: "things", label: "Lotus", arts: ["lotus"], words: ["lotus", "kamal", "pond", "कमल"], icon: "leaf"),
        Idea(id: "aurora", cat: "things", label: "Aurora", arts: ["aurora"], words: ["aurora", "northern lights"], icon: "wind"),
        Idea(id: "memory", cat: "moods", label: "Memories", arts: ["letter", "typewriter"], words: ["letter", "khat", "chitthi", "purani", "yaad", "yaadein", "memory", "memories", "याद", "यादें", "ख़त", "खत"], icon: "envelope"),
        Idea(id: "home", cat: "places", label: "Home", arts: ["jharokha"], words: ["window", "ghar", "home", "jharokha", "khidki", "घर", "खिड़की"], icon: "house"),
        Idea(id: "festive", cat: "moods", label: "Festive", arts: ["marigold", "mandala"], words: ["festival", "marigold", "genda", "shaadi", "wedding", "tyohar", "त्योहार"], icon: "circle.hexagongrid"),
    ]
    static let styles: [(String, String)] = [("animation", "Animation"), ("illustration", "Illustration"), ("sketch", "Sketch")]

    static func words(in t: String) -> [String] {
        let s = " " + t.lowercased() + " "
        return ideas.filter { i in i.words.contains { w in
            if w.unicodeScalars.contains(where: { (0x0900...0x097F).contains($0.value) }) { return s.contains(w) }
            return s.range(of: "[^a-z]" + NSRegularExpression.escapedPattern(for: w) + "[^a-z]", options: .regularExpression) != nil
        } }.map(\.id)
    }
    private func idea(_ id: String) -> Idea? { Self.ideas.first { $0.id == id } }

    var body: some View {
        ZStack {
            LinearGradient(colors: [Color(hex: "#FFFDFB"), Color(hex: "#F7EEE8"), .white], startPoint: .top, endPoint: .bottom).ignoresSafeArea()
            RadialGradient(colors: [Color(hex: "#F0C9B0").opacity(0.35), .clear], center: .center, startRadius: 10, endRadius: 320).ignoresSafeArea()

            VStack(spacing: 0) {
                ZStack {
                    Text("Image Playground").font(.sf(18, .semibold)).foregroundStyle(Color(hex: "#2B211B"))
                    HStack {
                        Button("Cancel") { onCancel() }.font(.sf(17)).foregroundStyle(Color(hex: "#2B211B"))
                        Spacer()
                        Button("Done") {
                            guard let r = results[safe: cur] else { return }
                            onDone(r.image, style == "sketch" ? "#1C1C1E" : r.fg, style)
                        }
                        .font(.sf(17, .semibold))
                        .foregroundStyle(results.isEmpty || busy ? Color(hex: "#D3C7BC") : theme.tint)
                        .disabled(results.isEmpty || busy)
                    }
                }
                .padding(.horizontal, 20).padding(.top, 8)

                HStack(spacing: 8) {
                    ForEach(Self.styles.indices, id: \.self) { n in
                        let k = Self.styles[n].0, l = Self.styles[n].1
                        Button { withAnimation(.snappy) { style = k } } label: {
                            HStack(spacing: 8) {
                                styleDot(k).frame(width: 24, height: 24).clipShape(Circle())
                                Text(l).font(.sf(14, .semibold))
                            }
                            .foregroundStyle(style == k ? .white : Color(hex: "#2B211B"))
                            .padding(.leading, 6).padding(.trailing, 12).frame(height: 36)
                            .background(Capsule().fill(style == k ? theme.tint : .white))
                            .overlay(Capsule().strokeBorder(Color(hex: "#342820").opacity(style == k ? 0 : 0.1)))
                        }.buttonStyle(.press)
                    }
                }
                .padding(.top, 16)

                ZStack {
                    preview.frame(width: 252, height: 315)
                    ForEach(Array(chosen.prefix(6).enumerated()), id: \.element) { k, id in
                        if let i = idea(id) {
                            Button { remove(id) } label: {
                                VStack(spacing: 4) {
                                    Image(systemName: i.icon).font(.system(size: 18)).foregroundStyle(Color(hex: "#5A4537"))
                                        .frame(width: 46, height: 46).background(Circle().fill(.white))
                                        .shadow(color: .black.opacity(0.12), radius: 6, y: 3)
                                        .overlay(alignment: .topTrailing) {
                                            Image(systemName: "xmark").font(.system(size: 7, weight: .bold)).foregroundStyle(.white)
                                                .frame(width: 16, height: 16).background(Circle().fill(Color(hex: "#5A4537"))).offset(x: 3, y: -3)
                                        }
                                    Text(i.label).font(.sf(11, .semibold)).foregroundStyle(Color(hex: "#5A4537"))
                                }
                            }
                            .buttonStyle(.press)
                            .offset(slot(k))
                            .transition(.scale.combined(with: .opacity))
                        }
                    }
                }
                .frame(height: 340)
                .padding(.top, 14)

                if !results.isEmpty && !busy {
                    HStack(spacing: 6) {
                        ForEach(results.indices, id: \.self) { i in
                            Capsule().fill(i == cur ? theme.tint : Color(hex: "#D9CEC3")).frame(width: i == cur ? 16 : 6, height: 6)
                                .onTapGesture { cur = i }
                        }
                        Button { batch += 1; generate() } label: {
                            Label("More", systemImage: "arrow.clockwise").font(.sf(13, .semibold)).foregroundStyle(theme.tint)
                        }.padding(.leading, 10)
                    }
                    .padding(.top, 8)
                }

                Text(hint).font(.sf(15)).foregroundStyle(Color(hex: "#8A7262")).padding(.top, 12)
                    .onTapGesture { if !described.isEmpty { described = ""; refresh() } }

                HStack(spacing: 8) {
                    ForEach(categories.indices, id: \.self) { n in
                        let k = categories[n].0, l = categories[n].1
                        Button { withAnimation(.snappy) { cat = k } } label: {
                            Text(l).font(.sf(15, .semibold))
                                .foregroundStyle(cat == k ? .white : Color(hex: "#76513E"))
                                .padding(.horizontal, 14).frame(height: 34)
                                .background(Capsule().fill(cat == k ? theme.tint : .white))
                                .overlay(Capsule().strokeBorder(Color(hex: "#342820").opacity(cat == k ? 0 : 0.12)))
                        }.buttonStyle(.press)
                    }
                    Spacer()
                }
                .padding(.horizontal, 20).padding(.top, 16)

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 14) {
                        ForEach(ideasInCat, id: \.id) { i in
                            let on = chosen.contains(i.id)
                            Button { toggle(i.id) } label: {
                                VStack(spacing: 7) {
                                    Image(systemName: i.icon).font(.system(size: 20)).foregroundStyle(on ? .white : Color(hex: "#3B2A20"))
                                        .frame(width: 54, height: 54)
                                        .background(Circle().fill(on ? theme.tint : .white))
                                        .overlay(Circle().strokeBorder(Color(hex: "#342820").opacity(on ? 0 : 0.08)))
                                        .shadow(color: .black.opacity(0.06), radius: 5, y: 3)
                                    Text(i.label).font(.sf(13, .medium)).foregroundStyle(Color(hex: "#5A4537"))
                                }
                            }.buttonStyle(.press)
                        }
                    }
                    .padding(.horizontal, 20).padding(.vertical, 10)
                }

                Spacer(minLength: 0)

                HStack(spacing: 10) {
                    Image(systemName: "pencil").font(.system(size: 16)).foregroundStyle(Color(hex: "#5A4537"))
                        .frame(width: 40, height: 40).background(Circle().fill(theme.fill))
                    TextField("Describe a background…", text: $input).font(.sf(17)).focused($focus)
                        .submitLabel(.go).onSubmit(submit)
                    Button(action: submit) {
                        Image(systemName: "arrow.up").font(.system(size: 16, weight: .bold)).foregroundStyle(.white)
                            .frame(width: 40, height: 40).background(Circle().fill(theme.tint))
                    }
                }
                .padding(6)
                .background(Capsule().fill(.white))
                .overlay(Capsule().strokeBorder(Color(hex: "#342820").opacity(0.08)))
                .shadow(color: .black.opacity(0.06), radius: 10, y: 4)
                .padding(.horizontal, 16).padding(.bottom, 8)
            }
        }
        .onAppear {
            poemIdeas = Self.words(in: poemText)
            if chosen.isEmpty { chosen = Array(poemIdeas.prefix(2)) }
            cat = poemIdeas.isEmpty ? "things" : "poem"
            if !chosen.isEmpty { generate() }
        }
    }


    @ViewBuilder private var preview: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 34, style: .continuous).fill(LinearGradient(colors: [Color(hex: "#F8F1EC"), Color(hex: "#F4EAE6")], startPoint: .top, endPoint: .bottom))
            if let r = results[safe: cur] {
                styled(Image(r.image).resizable().scaledToFill())
                    .frame(width: 252, height: 315).clipped()
                    .blur(radius: busy ? 10 : 0).opacity(busy ? 0.6 : 1)
                    .gesture(DragGesture().onEnded { v in
                        guard results.count > 1 else { return }
                        if v.translation.width < -40 { cur = (cur + 1) % results.count }
                        if v.translation.width > 40 { cur = (cur - 1 + results.count) % results.count }
                    })
            }
            if busy {
                Text("Creating…").font(.sf(16, .semibold)).foregroundStyle(Color(hex: "#5A4537"))
                    .padding(.horizontal, 16).frame(height: 36).background(Capsule().fill(.white.opacity(0.85)))
            } else if results.isEmpty {
                VStack(spacing: 12) {
                    Image(systemName: "sparkle").font(.system(size: 30, weight: .light)).foregroundStyle(Color(hex: "#5A4537"))
                    Text("Pick ideas below\nor describe a scene").font(.sf(17, .semibold)).multilineTextAlignment(.center).foregroundStyle(Color(hex: "#5A4537"))
                    Text("Rain, chaand, shaam ki dhoop…").font(.sf(14)).foregroundStyle(Color(hex: "#8A7262"))
                }
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 34, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 34, style: .continuous).strokeBorder(.white.opacity(0.8), lineWidth: 1))
        .shadow(color: Color(hex: "#B08A72").opacity(0.3), radius: 22, y: 16)
    }

    @ViewBuilder private func styled(_ img: some View) -> some View {
        switch style {
        case "animation": img.saturation(1.35).contrast(1.05)
        case "sketch": img.grayscale(1).contrast(1.3).brightness(0.12).overlay(SketchLines().opacity(0.25))
        default: img
        }
    }

    @ViewBuilder private func styleDot(_ k: String) -> some View {
        switch k {
        case "animation": RadialGradient(colors: [Color(hex: "#FFD9A8"), Color(hex: "#E07A5F")], center: UnitPoint(x: 0.35, y: 0.3), startRadius: 0, endRadius: 14)
        case "illustration": LinearGradient(colors: [Color(hex: "#F6E3D0"), Color(hex: "#C9A27E")], startPoint: .topLeading, endPoint: .bottomTrailing)
        default: ZStack { Color(hex: "#FBF6EE"); SketchLines() }
        }
    }

    private var categories: [(String, String)] {
        var c = [("moods", "Moods"), ("places", "Places"), ("things", "Things")]
        if !poemIdeas.isEmpty { c.insert(("poem", "From your poem"), at: 0) }
        return c
    }
    private var ideasInCat: [Idea] { cat == "poem" ? Self.ideas.filter { poemIdeas.contains($0.id) } : Self.ideas.filter { $0.cat == cat } }
    private var hint: String {
        if !described.isEmpty { return "“\(described)”  ✕" }
        return chosen.isEmpty ? "Your ideas float around the picture" : "Tap an idea bubble to remove it"
    }
    private func slot(_ k: Int) -> CGSize {
        [CGSize(width: -150, height: -110), CGSize(width: 150, height: -125), CGSize(width: -158, height: 10),
         CGSize(width: 156, height: -10), CGSize(width: -146, height: 120), CGSize(width: 148, height: 112)][k % 6]
    }

    private func toggle(_ id: String) {
        withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) {
            if let i = chosen.firstIndex(of: id) { chosen.remove(at: i) } else { chosen.append(id) }
        }
        batch = 0; refresh()
    }
    private func remove(_ id: String) { withAnimation { chosen.removeAll { $0 == id } }; refresh() }
    private func refresh() { if chosen.isEmpty && described.isEmpty { results = [] } else { generate() } }
    private func submit() {
        let v = input.trimmingCharacters(in: .whitespaces)
        if v.isEmpty && chosen.isEmpty { focus = true; return }
        if !v.isEmpty {
            described = v; input = ""
            for w in Self.words(in: v) where !chosen.contains(w) { chosen.append(w) }
        }
        focus = false; batch = 0; generate()
    }
    private func generate() {
        var ids = Self.words(in: described) + chosen
        ids = ids.enumerated().filter { ids.firstIndex(of: $0.element) == $0.offset }.map(\.element)
        var arts: [String] = []
        for id in ids { for a in idea(id)?.arts ?? [] where !arts.contains(a) { arts.append(a) } }
        let pool = templates.filter { $0.image != nil }
        var h: UInt32 = 7
        for c in (ids.joined(separator: "|") + "|" + described).unicodeScalars { h = h &* 31 &+ UInt32(c.value) }
        var res: [Result] = []
        for k in 0..<4 {
            if !arts.isEmpty && !(arts.count == 1 && k == 3) {
                let a = arts[(k + batch) % arts.count]
                let t = pool.first { $0.art == a }
                res.append(Result(image: "tpl_" + a, fg: t?.fg ?? "#FFFFFF"))
            } else if !pool.isEmpty {
                let t = pool[Int((h &+ UInt32(batch * 4 + k)) % UInt32(pool.count))]
                res.append(Result(image: t.image!, fg: t.fg))
            }
        }
        busy = true; cur = 0
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.9) {
            withAnimation(.easeOut(duration: 0.35)) { results = res; busy = false }
        }
    }
}

struct SketchLines: View {
    var body: some View {
        Canvas { ctx, size in
            var x: CGFloat = -size.height
            while x < size.width {
                var p = Path(); p.move(to: CGPoint(x: x, y: size.height)); p.addLine(to: CGPoint(x: x + size.height, y: 0))
                ctx.stroke(p, with: .color(Color(hex: "#B39A86")), lineWidth: 1)
                x += 4
            }
        }
    }
}

extension Array {
    subscript(safe i: Int) -> Element? { indices.contains(i) ? self[i] : nil }
}
