import SwiftUI

struct GameView: View {
    let game: String
    let fromHome: Bool
    @EnvironmentObject var learn: LearnStore
    @EnvironmentObject var router: Router
    var body: some View {
        Group {
            if learn.games[game]?.type == "assoc" { AssociationGame(fromHome: fromHome) }
            else { QuizGame(game: game, fromHome: fromHome) }
        }
        .onAppear { router.hideTabBar = true }
        .onDisappear { router.hideTabBar = false }
    }
}
struct GameTop: View {
    let pct: Double
    @EnvironmentObject var learn: LearnStore
    @Environment(\.dismiss) var dismiss
    var body: some View {
        HStack(spacing: 12) {
            Button { dismiss() } label: {
                Image(systemName: "chevron.left").font(.system(size: 17, weight: .bold)).foregroundStyle(Color(hex: "#6B3E22"))
                    .frame(width: 40, height: 40).background(Circle().fill(Color(hex: "#F6EBDD")))
            }
            GeometryReader { g in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color(hex: "#F1E6D8"))
                    Capsule().fill(LinearGradient(colors: [Color(hex: "#F2A65A"), Color(hex: "#E8541E")], startPoint: .leading, endPoint: .trailing))
                        .frame(width: max(10, g.size.width * pct))
                        .animation(.spring(response: 0.5, dampingFraction: 0.8), value: pct)
                }
            }.frame(height: 10)
            HStack(spacing: 3) {
                Image(systemName: "flame.fill").font(.system(size: 14)).foregroundStyle(Color(hex: "#F0541E"))
                Text("\(learn.streak)").font(.sf(15, .bold)).foregroundStyle(Color(hex: "#6B3E22"))
            }
        }
        .padding(.horizontal, 20).padding(.top, 6)
    }
}

struct QuizGame: View {
    let game: String
    let fromHome: Bool
    @EnvironmentObject var learn: LearnStore
    @EnvironmentObject var toaster: Toaster
    @Environment(\.theme) var theme
    @Environment(\.dismiss) var dismiss
    @State private var qs: [LearnQuestion] = []
    @State private var opts: [String] = []
    @State private var i = 0
    @State private var score = 0
    @State private var picked: String?
    @State private var finished = false
    @State private var level = 1
    @State private var xp: String?

    var body: some View {
        let G = learn.games[game]
        let S = G.flatMap { learn.skills[$0.skill] }
        VStack(spacing: 0) {
            GameTop(pct: finished ? 1 : Double(i) / Double(max(qs.count, 1)))
            ScrollView(showsIndicators: false) {
                if finished { endView(G, S) }
                else if qs.indices.contains(i) { questionView(G, qs[i]) }
            }
        }
        .background(theme.bg)
        .overlay(alignment: .center) {
            if let xp { Text(xp).font(.sf(17, .heavy)).foregroundStyle(Color(hex: "#E8541E")).transition(.move(edge: .bottom).combined(with: .opacity)) }
        }
        .onAppear(perform: start)
    }

    private func start() {
        guard let G = learn.games[game], let list = G.qs else { return }
        level = min((learn.cleared[game] ?? 0) + 1, 3)
        qs = list.shuffled(); i = 0; score = 0; picked = nil; finished = false
        opts = qs.first?.o.shuffled() ?? []
    }

    private func questionView(_ G: LearnGame?, _ Q: LearnQuestion) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            ZStack(alignment: .bottomLeading) {
                SceneImage(name: LearnStore.skillArt[G?.skill ?? "word"] ?? "learn_word")
                LinearGradient(colors: [Color(hex: "#0E0A14").opacity(0.15), Color(hex: "#0E0A14").opacity(0.6)], startPoint: .top, endPoint: .bottom)
                VStack(alignment: .leading, spacing: 8) {
                    Text("\((G?.name ?? "").uppercased()) · LEVEL \(level) · \(i + 1) OF \(qs.count)").font(.sf(11, .semibold)).tracking(1).foregroundStyle(.white.opacity(0.85))
                    Text(Q.q).font(.serif(23, .bold)).foregroundStyle(.white)
                    if let ctx = Q.ctx { Text(ctx).font(.serifItalic(16)).foregroundStyle(.white.opacity(0.9)) }
                }.padding(18)
            }
            .frame(minHeight: 190)
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))

            Text(G?.ask ?? "").font(.sf(14, .semibold)).foregroundStyle(theme.label2)
            ForEach(Array(opts.enumerated()), id: \.offset) { n, o in
                let right = o == Q.o[0]
                let state: Int = picked == nil ? 0 : (right ? 1 : (picked == o ? 2 : 0))
                Button { answer(o, Q) } label: {
                    HStack(spacing: 12) {
                        Text(["A", "B", "C", "D"][n % 4]).font(.sf(13, .bold)).foregroundStyle(state == 1 ? .white : state == 2 ? .white : Color(hex: "#6B3E22"))
                            .frame(width: 28, height: 28).background(Circle().fill(state == 1 ? Palette.finished : state == 2 ? Color(hex: "#C2405E") : Color(hex: "#F6EBDD")))
                        Text(o).font(.sf(16, .medium)).foregroundStyle(theme.label).multilineTextAlignment(.leading)
                        Spacer()
                    }
                    .padding(14)
                    .background(RoundedRectangle(cornerRadius: 16).fill(state == 1 ? Palette.finishedBg : state == 2 ? Color(hex: "#FBE3E8") : theme.card))
                    .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(state == 1 ? Palette.finished : state == 2 ? Color(hex: "#C2405E") : theme.sep, lineWidth: state == 0 ? 1 : 1.5))
                }
                .buttonStyle(PressStyle(scale: 0.98)).disabled(picked != nil)
            }
            if let p = picked {
                let ok = p == Q.o[0]
                VStack(alignment: .leading, spacing: 8) {
                    Text(ok ? "Nice catch." : "Not quite. It’s “\(Q.o[0])”.").font(.sf(17, .bold)).foregroundStyle(ok ? Palette.finished : Color(hex: "#A23B2A"))
                    Text(Q.why).font(.sf(15)).foregroundStyle(theme.label)
                    Button(i + 1 < qs.count ? "Continue" : "See result") { next() }.buttonStyle(PrimaryButton(full: true)).padding(.top, 6)
                }
                .padding(16)
                .background(RoundedRectangle(cornerRadius: 18).fill(ok ? Palette.finishedBg.opacity(0.6) : Color(hex: "#FBE3E8").opacity(0.6)))
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .padding(20)
    }

    private func answer(_ o: String, _ Q: LearnQuestion) {
        withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) { picked = o }
        if o == Q.o[0] { score += 1; learn.correct += 1; Haptic.success(); flashXP("+5 XP") } else { Haptic.tap() }
    }
    private func next() {
        if i + 1 < qs.count { withAnimation { i += 1; picked = nil; opts = qs[i].o.shuffled() } }
        else {
            let pass = score >= 3
            if pass { learn.cleared[game] = min(3, (learn.cleared[game] ?? 0) + 1); flashXP("+20 XP") }
            if score == qs.count { learn.perfect += 1 }
            withAnimation { finished = true }
        }
    }
    private func flashXP(_ t: String) {
        withAnimation(.spring) { xp = t }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.9) { withAnimation { xp = nil } }
    }

    private func endView(_ G: LearnGame?, _ S: LearnSkill?) -> some View {
        let pass = score >= 3
        let c = learn.cleared[game] ?? 0
        return VStack(spacing: 14) {
            Text("\(score)/\(qs.count)").font(.serif(34, .bold)).foregroundStyle(.white)
                .frame(width: 130, height: 130)
                .background(Circle().fill(LinearGradient(colors: (LearnStore.skillTint[G?.skill ?? "word"] ?? ["#3B2030", "#94566A"]).map { Color(hex: $0) }, startPoint: .topLeading, endPoint: .bottomTrailing)))
                .overlay(Circle().strokeBorder(Color(hex: "#F2A65A"), lineWidth: 5).padding(-6))
                .padding(.top, 40)
            Text(pass ? "Level \(level) cleared" : "So close").font(.sf(26, .bold))
            Text(pass ? "\(G?.name ?? "") level \(level) done. One step closer to your next badge." : "Get 3 of 4 right to clear the level. Give it another go.")
                .font(.sf(15)).foregroundStyle(theme.label2).multilineTextAlignment(.center).padding(.horizontal, 30)
            Button(pass && c < 3 ? "Play level \(c + 1)" : (pass ? "Play again" : "Try again")) { start() }.buttonStyle(PrimaryButton(full: true)).padding(.horizontal, 30).padding(.top, 10)
            Button("Back to \(fromHome ? "Learn" : (S?.name ?? "Learn"))") { dismiss() }.buttonStyle(TintedButton(full: true)).padding(.horizontal, 30)
        }
        .frame(maxWidth: .infinity)
    }
}

struct AssociationGame: View {
    let fromHome: Bool
    @EnvironmentObject var learn: LearnStore
    @EnvironmentObject var toaster: Toaster
    @Environment(\.theme) var theme
    @Environment(\.dismiss) var dismiss
    @State private var words: [String] = []
    @State private var input = ""
    @State private var hint = ""
    @State private var level = 1
    @State private var done = false
    @FocusState private var focused: Bool
    private let goal = 5
    private let slots: [(CGFloat, CGFloat)] = [(0.30, 0.12), (0.64, 0.20), (0.80, 0.42), (0.54, 0.52), (0.74, 0.70), (0.40, 0.76), (0.68, 0.88)]
    private let prompts = ["What does <b>%</b> bring to mind?", "<b>%</b>… where does that lead you?", "Follow <b>%</b> one step further.", "What sits beside <b>%</b>?", "One last word after <b>%</b>."]

    var added: Int { max(0, words.count - 1) }

    var body: some View {
        VStack(spacing: 0) {
            GameTop(pct: Double(added) / Double(goal))
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 14) {
                    sky
                    if done {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Thread complete · Level \(level) cleared").font(.sf(17, .bold)).foregroundStyle(Palette.finished)
                            Text(words.joined(separator: " → ")).font(.serifItalic(16)).foregroundStyle(theme.label)
                            let c = learn.cleared["assoc"] ?? 0
                            Button(c < 3 ? "Play level \(c + 1)" : "Play again") { reset() }.buttonStyle(PrimaryButton(full: true)).padding(.top, 6)
                            Button("Back to \(fromHome ? "Learn" : "Word Cards")") { dismiss() }.buttonStyle(TintedButton(full: true))
                        }
                        .padding(16).background(RoundedRectangle(cornerRadius: 18).fill(Palette.finishedBg.opacity(0.6)))
                    } else {
                        HStack(spacing: 10) {
                            TextField("Type the next word…", text: $input)
                                .textInputAutocapitalization(.never).autocorrectionDisabled()
                                .focused($focused).submitLabel(.done).onSubmit(addWord)
                                .padding(.horizontal, 16).frame(height: 50)
                                .background(RoundedRectangle(cornerRadius: 16).fill(theme.card))
                                .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(theme.sep))
                            Button("Add word", action: addWord).buttonStyle(PrimaryButton())
                        }
                        if !hint.isEmpty { Text(hint).font(.sf(13)).foregroundStyle(Color(hex: "#A23B2A")) }
                    }
                }
                .padding(20)
            }
        }
        .background(theme.bg)
        .onAppear { reset() }
    }

    private var sky: some View {
        ZStack(alignment: .topLeading) {
            SceneImage(name: "learn_hero")
            LinearGradient(colors: [Color(hex: "#0E0A14").opacity(0.15), Color(hex: "#0E0A14").opacity(0.5)], startPoint: .top, endPoint: .bottom)
            GeometryReader { g in
                // thread
                Path { p in
                    for (k, _) in words.enumerated() {
                        let s = slots[k], pt = CGPoint(x: g.size.width * s.0, y: g.size.height * s.1)
                        if k == 0 { p.move(to: pt) } else { p.addLine(to: pt) }
                    }
                }.stroke(Color(hex: "#FFE7DD").opacity(0.45), style: StrokeStyle(lineWidth: 1.2, dash: [3, 4]))
                ForEach(Array(words.enumerated()), id: \.offset) { k, w in
                    Text(w).font(.serifItalic(17)).foregroundStyle(Color(hex: "#3B2030"))
                        .padding(.horizontal, 12).frame(height: 32)
                        .background(Capsule().fill(Color(hex: "#FCE7DD")))
                        .shadow(color: Color(hex: "#FFD98A").opacity(0.6), radius: 8)
                        .position(x: g.size.width * slots[k].0, y: g.size.height * slots[k].1)
                        .transition(.asymmetric(insertion: .offset(y: 200).combined(with: .opacity), removal: .opacity))
                }
                if !done, words.count < slots.count {
                    Text("?").font(.serifItalic(17)).foregroundStyle(.white.opacity(0.7))
                        .frame(width: 34, height: 32).overlay(Capsule().strokeBorder(.white.opacity(0.5), style: StrokeStyle(lineWidth: 1, dash: [3, 3])))
                        .position(x: g.size.width * slots[words.count].0, y: g.size.height * slots[words.count].1)
                }
            }
            VStack(alignment: .leading, spacing: 6) {
                Text("WORD ASSOCIATION · LEVEL \(level) · \(min(added + 1, goal)) OF \(goal)").font(.sf(10, .semibold)).tracking(1).foregroundStyle(.white.opacity(0.85))
                promptText.font(.serif(19)).foregroundStyle(.white)
                HStack(spacing: 5) { ForEach(0..<goal, id: \.self) { n in Capsule().fill(n < added ? Color(hex: "#FFD98A") : .white.opacity(0.3)).frame(width: 22, height: 5) } }
            }
            .padding(16).frame(maxHeight: .infinity, alignment: .bottomLeading)
        }
        .frame(height: 340)
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    private var promptText: Text {
        if done { return Text("Your thread is woven.") }
        let raw = prompts[min(added, prompts.count - 1)]
        let parts = raw.components(separatedBy: "<b>%</b>")
        return Text(parts[0]) + Text(words.last ?? "").bold().italic() + Text(parts.count > 1 ? parts[1] : "")
    }

    private func reset() {
        level = min((learn.cleared["assoc"] ?? 0) + 1, 3)
        words = [["moon", "rain", "ink"][level - 1]]; input = ""; hint = ""; done = false
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { focused = true }
    }
    private func addWord() {
        let v = input.lowercased().filter { $0.isLetter || $0 == "'" || $0 == " " || $0 == "-" }.trimmingCharacters(in: .whitespaces)
        if v.isEmpty { hint = "Type a word first (letters only)."; return }
        if words.contains(v) { hint = "“\(v)” is already in your thread. Try a new word."; return }
        hint = ""; input = ""
        withAnimation(.spring(response: 0.6, dampingFraction: 0.75)) { words.append(v) }
        learn.words += 1; Haptic.soft()
        if added >= goal {
            learn.cleared["assoc"] = min(3, (learn.cleared["assoc"] ?? 0) + 1)
            Haptic.success(); toaster.show("Level \(level) cleared")
            withAnimation { done = true }; focused = false
        }
    }
}
