import SwiftUI
import Speech
import AVFoundation

struct MyInstantsSheet: View {
    let onPick: (String) -> Void
    @EnvironmentObject var store: Store
    @Environment(\.theme) var theme
    @Environment(\.dismiss) var dismiss
    @State private var tab = "My Instants"
    var body: some View {
        VStack(spacing: 0) {
            SheetGrab()
            SheetNav(title: tab) { dismiss() }
            Segmented(items: ["My Instants", "My Words"], selection: $tab).padding(.horizontal, 12)
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    Text(tab == "My Instants" ? "Tap an instant to add it to this poem." : "Tap a word or line to add it to this poem.")
                        .font(.sf(13).italic()).foregroundStyle(theme.label2).padding(.top, 14)
                    if tab == "My Instants" {
                        ForEach(store.instants) { p in
                            Button { onPick(p.lines); dismiss() } label: {
                                VStack(alignment: .leading, spacing: 6) {
                                    if let ph = p.blocks.first(where: { $0.t == "photo" }) {
                                        StoredImage(name: ph.file ?? ph.v).frame(width: 52, height: 52).clipShape(RoundedRectangle(cornerRadius: 10))
                                    }
                                    Text(p.title).font(.sf(15, .semibold)).foregroundStyle(theme.label)
                                    Text(p.lines.replacingOccurrences(of: "\n", with: " ")).font(.sf(13).italic()).foregroundStyle(theme.label2).lineLimit(3)
                                        .multilineTextAlignment(.leading)
                                    Text(TimeText.agoShort(p.ts)).font(.sf(11)).foregroundStyle(Palette.gray)
                                }
                                .frame(maxWidth: .infinity, alignment: .leading).padding(12)
                                .background(RoundedRectangle(cornerRadius: 16).fill(theme.card))
                                .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(Palette.instantOrange.opacity(0.35), lineWidth: 1.2))
                            }.buttonStyle(PressStyle(scale: 0.98))
                        }
                    } else if store.myWords.isEmpty {
                        Text("Nothing here yet. Keep words and lines in Collections → My Words.").emptyStyle()
                    } else {
                        ForEach(store.myWords) { w in
                            Button { onPick(w.t); dismiss() } label: {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(w.t).font(.serifItalic(16)).foregroundStyle(Palette.brown)
                                    if !w.note.isEmpty { Text(w.note).font(.sf(12)).foregroundStyle(theme.label2) }
                                }.frame(maxWidth: .infinity, alignment: .leading).padding(12)
                                    .background(RoundedRectangle(cornerRadius: 14).fill(theme.card))
                                    .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(theme.sep))
                            }.buttonStyle(.plain)
                        }
                    }
                }.padding(.horizontal, 12).padding(.bottom, 30)
            }
        }
        .background(theme.bg)
    }
}

struct PoetSheet: View {
    @Binding var text: String
    @Binding var scheme: Bool
    @Binding var syllables: Bool
    let onInsert: (String) -> Void
    @Environment(\.theme) var theme
    @Environment(\.dismiss) var dismiss
    @State private var q = ""
    @State private var tab = "Rhymes"
    @State private var results: [String] = []
    @State private var meanings: [(String, String)] = []
    @State private var loading = false
    @State private var message = "Type or paste a word above, or select a word in your poem."

    var body: some View {
        VStack(spacing: 0) {
            SheetGrab()
            SheetNav(title: "Poet") { dismiss() }
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    VStack(spacing: 0) {
                        SwitchRow(title: "Rhyme scheme", on: $scheme)
                        Divider().padding(.leading, 14)
                        SwitchRow(title: "Syllables", on: $syllables)
                    }
                    .background(RoundedRectangle(cornerRadius: 12).fill(theme.card))
                    .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(theme.sep))

                    HStack {
                        TextField("Type or paste a word", text: $q)
                            .textInputAutocapitalization(.never).autocorrectionDisabled()
                            .submitLabel(.search).onSubmit { Task { await lookup() } }
                        Button { Task { await lookup() } } label: {
                            Image(systemName: "magnifyingglass").font(.system(size: 14, weight: .bold)).foregroundStyle(.white)
                                .frame(width: 30, height: 30).background(RoundedRectangle(cornerRadius: 8).fill(Color(hex: "#1E8A86")))
                        }
                    }
                    .padding(.leading, 14).padding(.trailing, 6).frame(height: 44)
                    .background(RoundedRectangle(cornerRadius: 12).fill(theme.card))
                    .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(theme.sep))

                    Segmented(items: ["Rhymes", "Meaning", "Similar"], selection: $tab)
                        .onChange(of: tab) { _, _ in Task { await lookup() } }

                    if loading { ProgressView().frame(maxWidth: .infinity).padding() }
                    else if tab == "Meaning" && !meanings.isEmpty {
                        ForEach(Array(meanings.enumerated()), id: \.offset) { _, m in
                            VStack(alignment: .leading, spacing: 3) {
                                Text(m.0).font(.sf(12, .semibold)).foregroundStyle(theme.tint)
                                Text(m.1).font(.sf(15)).foregroundStyle(theme.label)
                            }
                        }
                    } else if !results.isEmpty {
                        FlowLayout(spacing: 8) {
                            ForEach(results, id: \.self) { w in
                                Button { onInsert(w) } label: {
                                    Text(w).font(.sf(15)).foregroundStyle(theme.label).padding(.horizontal, 14).frame(height: 34)
                                        .background(Capsule().fill(theme.fill))
                                }.buttonStyle(.press)
                            }
                        }
                        Text("Tap a word to add it to your poem.").font(.sf(12).italic()).foregroundStyle(theme.label2)
                    } else {
                        Text(message).font(.sf(14).italic()).foregroundStyle(theme.label2).padding(.top, 20)
                    }
                }
                .padding(.horizontal, 12).padding(.bottom, 30)
            }
        }
        .background(theme.bg)
        .onAppear {
            let last = text.split(whereSeparator: { $0 == " " || $0 == "\n" }).last.map(String.init) ?? ""
            q = last.filter { $0.isLetter || $0 == "'" || $0 == "-" }
            if !q.isEmpty { Task { await lookup() } }
        }
    }

    private func lookup() async {
        let w = q.lowercased().trimmingCharacters(in: .whitespaces).filter { $0.isLetter || " '-".contains($0) }
        guard !w.isEmpty else { results = []; meanings = []; message = "Type a word above, or select one in your poem."; return }
        loading = true; defer { loading = false }
        let enc = w.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? w
        do {
            if tab == "Meaning" {
                let url = URL(string: "https://api.dictionaryapi.dev/api/v2/entries/en/\(enc)")!
                let (data, _) = try await URLSession.shared.data(from: url)
                struct Entry: Decodable { struct M: Decodable { let partOfSpeech: String; let definitions: [D] }; struct D: Decodable { let definition: String }; let meanings: [M] }
                let e = try JSONDecoder().decode([Entry].self, from: data)
                meanings = e.flatMap { $0.meanings }.prefix(5).compactMap { m in m.definitions.first.map { (m.partOfSpeech, $0.definition) } }
                results = []
                if meanings.isEmpty { message = "No meaning found for “\(w)”." }
            } else {
                let rel = tab == "Rhymes" ? "rel_rhy" : "ml"
                let url = URL(string: "https://api.datamuse.com/words?\(rel)=\(enc)&max=30")!
                let (data, _) = try await URLSession.shared.data(from: url)
                struct W: Decodable { let word: String }
                results = try JSONDecoder().decode([W].self, from: data).map(\.word)
                meanings = []
                if results.isEmpty { message = "No \(tab.lowercased()) found for “\(w)”." }
            }
        } catch {
            results = offlineRhymes(w); meanings = []
            message = results.isEmpty ? "You seem to be offline. Try again when you’re connected." : message
        }
    }

    private func offlineRhymes(_ w: String) -> [String] {
        guard tab == "Rhymes" else { return [] }
        let bank = "rain pain gain train chain plain again remain vain lane grain brain stain night light bright sight flight tight might write right white delight tonight fight love above dove glove day way say stay gray play away sway pray heart part art start apart smart dream stream seem gleam beam team sea free tea me see be tree three key sky high fly why sigh lie cry by goodbye home roam stone alone known shown grown moon soon tune noon june spoon"
            .split(separator: " ").map(String.init)
        let key = Meter.rhymeKey(w)
        return bank.filter { $0 != w && Meter.rhymeKey($0) == key }
    }
}

struct AISheet: View {
    let onUse: (String) -> Void
    @Environment(\.theme) var theme
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var toaster: Toaster
    @State private var prompt = ""
    @State private var started = false
    @State private var mood = "Nostalgic"
    @State private var language = "English"
    @State private var length = "Short"
    @State private var wi = 0
    @State private var yi = 0
    @State private var more = ""
    @State private var listening = false

    static let words = [["steam", "radio static", "cardamom", "loose bangles", "tin roof", "ladle", "humming", "wet earth", "Sunday light"],
                        ["monsoon", "chai", "windowsill", "old saree", "kettle", "puddles", "lullaby", "clay lamp", "tiles"]]
    static let ways = [[("Image", "Somewhere between the kettle’s whistle and the radio’s static, my mother is still humming."),
                        ("Question", "What does a kitchen remember when the rain arrives first?"),
                        ("Sound", "Sunday smelled of cardamom and rain on tin.")],
                       [("Image", "The steam on the window writes her name before I can."),
                        ("Question", "Who stirs the pot now that the rain has learned her song?"),
                        ("Sound", "Bangles, ladle, rain — the kitchen keeps her tune.")]]
    let shapes: [String: [String]] = ["Mood": ["Nostalgic", "Hopeful", "Melancholic", "Playful"], "Language": ["English", "Hindi", "Hinglish"], "Length": ["Short", "Medium", "Long"]]

    var body: some View {
        VStack(spacing: 0) {
            SheetGrab()
            SheetNav(title: "AI") { dismiss() }
            ScrollView {
                if started { startView } else { homeView }
            }
        }
        .background(theme.card)
        .overlay { if listening { ListeningOverlay(onDone: { t in listening = false; if !t.isEmpty { prompt = t; started = false } }, onCancel: { listening = false }) } }
    }

    private var homeView: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 12) {
                Image("ai_icon").resizable().frame(width: 30, height: 30)
                VStack(alignment: .leading, spacing: 1) {
                    Text("Tell me what you’re feeling").font(.sf(16, .semibold)).foregroundStyle(theme.label)
                    Text("I’ll find the words.").font(.sf(12)).foregroundStyle(theme.label2)
                }
            }
            VStack(alignment: .leading) {
                TextField("Tell me what you want to write about…", text: $prompt, axis: .vertical).lineLimit(3...5).font(.sf(15))
                Spacer(minLength: 12)
                HStack {
                    aiIcon("mic") { listening = true }
                    Button { prompt = ["The last train home on a rainy night", "A grandmother’s hands, flour and light", "Quiet anger, folded like a letter"].randomElement()! } label: {
                        Image("ai_icon").resizable().frame(width: 18, height: 18).frame(width: 34, height: 34).overlay(Circle().strokeBorder(theme.sep))
                    }
                    Spacer()
                    Button { withAnimation { started = true } } label: {
                        Image(systemName: "arrow.up").font(.system(size: 15, weight: .bold)).foregroundStyle(theme.onTint)
                            .frame(width: 34, height: 34).background(Circle().fill(theme.tint))
                    }
                }
            }
            .padding(12).frame(minHeight: 120)
            .background(RoundedRectangle(cornerRadius: 18).fill(theme.card))
            .overlay(RoundedRectangle(cornerRadius: 18).strokeBorder(LinearGradient(colors: [Color(hex: "#FF7A59"), Color(hex: "#F0589A"), Color(hex: "#9B72F2"), Color(hex: "#4C8DFF")], startPoint: .bottomLeading, endPoint: .topTrailing).opacity(0.5), lineWidth: 1.2))
            .shadow(color: Color(hex: "#9B72F2").opacity(0.15), radius: 10, y: 4)

            Text("SHAPE IT").font(.sf(11, .semibold)).tracking(0.8).foregroundStyle(theme.label2)
            FlowLayout(spacing: 8) {
                chip("Mood · \(mood)") { mood = next("Mood", mood) }
                chip("Language · \(language)") { language = next("Language", language) }
                chip("Length · \(length)") { length = next("Length", length) }
            }
            Text("TRY SAYING").font(.sf(11, .semibold)).tracking(0.8).foregroundStyle(theme.label2)
            FlowLayout(spacing: 8) {
                ForEach(["Rain + missing someone", "A memory I can’t name", "Funny, like a limerick", "Anger, but quietly"], id: \.self) { t in chip(t) { prompt = t } }
            }
            Text("Suggestions only — every word you keep is yours.").font(.sf(12).italic()).foregroundStyle(theme.label2).frame(maxWidth: .infinity).padding(.top, 6)
        }
        .padding(.horizontal, 14).padding(.bottom, 30)
    }

    private var startView: some View {
        let p = prompt.trimmingCharacters(in: .whitespaces).isEmpty ? "Mother’s kitchen, rainy Sunday" : prompt
        let sum = (p.count > 34 ? String(p.prefix(32)) + "…" : p) + " · " + mood
        return VStack(alignment: .leading, spacing: 14) {
            HStack {
                Image("ai_icon").resizable().frame(width: 18, height: 18)
                Text("Starting points").font(.sf(20, .bold))
                Spacer()
                CircleButton(system: "xmark", size: 30, iconSize: 12) { dismiss() }
            }
            Button { withAnimation { started = false } } label: {
                HStack(spacing: 6) { Text(sum).font(.sf(13)).lineLimit(1); Image(systemName: "pencil").font(.system(size: 11)) }
                    .foregroundStyle(theme.label).padding(.horizontal, 12).frame(height: 32)
                    .overlay(Capsule().strokeBorder(theme.sep)).background(Capsule().fill(theme.card))
            }
            HStack { Text("Words that might help").font(.sf(16, .semibold)); Spacer()
                Button { wi += 1 } label: { Image(systemName: "arrow.clockwise").foregroundStyle(theme.label2) } }
            FlowLayout(spacing: 8) { ForEach(Self.words[wi % 2], id: \.self) { w in chip(w) { toaster.show("“\(w)” noted") } } }
            Text("Ways to begin").font(.sf(16, .semibold)).padding(.top, 6)
            ForEach(Array(Self.ways[yi % 2].enumerated()), id: \.offset) { i, w in
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        HStack(spacing: 5) { Image("ai_icon").resizable().frame(width: 13, height: 13); Text(w.0).font(.sf(12, .medium)) }
                            .padding(.horizontal, 10).frame(height: 26)
                            .overlay(Capsule().strokeBorder(LinearGradient(colors: [Color(hex: "#F0589A"), Color(hex: "#4C8DFF")], startPoint: .leading, endPoint: .trailing), lineWidth: 1))
                        Spacer()
                        Button { yi += 1 } label: { Image(systemName: "arrow.clockwise").font(.system(size: 13, weight: .semibold)).foregroundStyle(theme.label).frame(width: 30, height: 30).background(Circle().fill(theme.fill)) }
                        Button { onUse(w.1); dismiss() } label: {
                            Text("↳ Use line").font(.sf(13, .semibold)).foregroundStyle(.white).padding(.horizontal, 12).frame(height: 30).background(Capsule().fill(Color(hex: "#2B211B")))
                        }
                    }
                    Text(w.1).font(.serifItalic(15)).foregroundStyle(Palette.brown).lineSpacing(3)
                }
                .padding(12)
                .background(RoundedRectangle(cornerRadius: 16).fill(theme.card))
                .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(Color(hex: "#9B72F2").opacity(0.25)))
                .id(i)
            }
            HStack(spacing: 8) {
                Image("ai_icon").resizable().frame(width: 16, height: 16)
                TextField("Ask for more… “make it sadder”", text: $more).font(.sf(14)).onSubmit { yi += 1; wi += 1; more = "" }
                aiIcon("mic") { listening = true }
            }
            .padding(.horizontal, 12).frame(height: 44).background(Capsule().fill(theme.fill))
        }
        .padding(.horizontal, 14).padding(.bottom, 30)
    }

    private func next(_ k: String, _ v: String) -> String { let l = shapes[k]!; return l[((l.firstIndex(of: v) ?? 0) + 1) % l.count] }
    private func chip(_ t: String, _ a: @escaping () -> Void) -> some View {
        Button(action: a) {
            Text(t).font(.sf(14)).foregroundStyle(theme.label).padding(.horizontal, 13).frame(height: 34)
                .background(Capsule().fill(theme.fill))
                .overlay(Capsule().strokeBorder(Color(hex: "#9B72F2").opacity(0.18)))
        }.buttonStyle(.press)
    }
    private func aiIcon(_ s: String, _ a: @escaping () -> Void) -> some View {
        Button(action: a) { Image(systemName: s).font(.system(size: 14)).foregroundStyle(theme.label).frame(width: 34, height: 34).overlay(Circle().strokeBorder(theme.sep)) }
    }
}

struct CoWriterPanel: View {
    let onPut: (String) -> Void
    let onClose: () -> Void
    @Environment(\.theme) var theme
    @State private var n = 0
    static let ghost = ["the way she counted the drops", "her humming folded into steam"]
    static let next = [["the tiles still cold under bare feet", "steam rising like a held breath", "and the rain keeps time for her"],
                       ["the kettle sings her name", "I stir the quiet into tea", "each drop a small old lullaby"]]
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(Self.ghost[n % 2] + "…").font(.serifItalic(14)).foregroundStyle(theme.label2)
                Spacer()
                Button { onPut(Self.ghost[n % 2]); n += 1 } label: {
                    HStack(spacing: 3) { Text("Accept"); Image(systemName: "chevron.right").font(.system(size: 9, weight: .bold)) }
                        .font(.sf(12, .semibold)).foregroundStyle(theme.onTint).padding(.horizontal, 10).frame(height: 26).background(Capsule().fill(theme.tint))
                }
            }
            Divider()
            HStack {
                Image("ai_icon").resizable().frame(width: 14, height: 14)
                Text("Next-line ideas").font(.sf(13, .semibold))
                Spacer()
                Button { n += 1 } label: { Image(systemName: "arrow.clockwise").font(.system(size: 13)) }
                Button { onClose() } label: { Image(systemName: "xmark").font(.system(size: 12, weight: .semibold)) }.padding(.leading, 8)
            }.foregroundStyle(theme.label2)
            ForEach(Self.next[n % 2], id: \.self) { l in
                Button { onPut(l); n += 1 } label: {
                    HStack { Text(l).font(.serifItalic(15)).foregroundStyle(Palette.brown); Spacer(); Image(systemName: "chevron.right").font(.system(size: 11)).foregroundStyle(theme.label2) }
                        .padding(.vertical, 6)
                }
            }
        }
        .padding(14)
        .background(RoundedRectangle(cornerRadius: 20).fill(.ultraThinMaterial).overlay(RoundedRectangle(cornerRadius: 20).fill(theme.card.opacity(0.75))))
        .overlay(RoundedRectangle(cornerRadius: 20).strokeBorder(Color(hex: "#9B72F2").opacity(0.25)))
        .shadow(color: .black.opacity(0.12), radius: 14, y: 6)
        .transition(.move(edge: .bottom).combined(with: .opacity))
    }
}

struct SaveToSheet: View {
    let poemID: String?
    let onSaved: (String) -> Void
    @EnvironmentObject var store: Store
    @Environment(\.theme) var theme
    @Environment(\.dismiss) var dismiss
    @State private var newCol = false
    @State private var name = ""
    var body: some View {
        VStack(spacing: 0) {
            SheetGrab()
            SheetNav(title: "Save to Collection", showDone: false) {}
            ScrollView {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 96), spacing: 14)], spacing: 16) {
                    ForEach(store.userCollections, id: \.self) { c in
                        let inIt = poemID.flatMap { store.poem($0) }?.cols.contains(c) ?? false
                        Button {
                            guard let id = poemID else { onSaved(c); dismiss(); return }
                            store.addToCollection(id, c); Haptic.success(); onSaved(c); dismiss()
                        } label: {
                            VStack(spacing: 6) {
                                HomeCollectionTile(collection: c, size: 70)
                                    .overlay(alignment: .topTrailing) { if inIt { Image(systemName: "checkmark.circle.fill").foregroundStyle(.white, theme.tint).font(.system(size: 20)).offset(x: 6, y: -6) } }
                                Text(c).font(.sf(13, .medium)).foregroundStyle(theme.label)
                            }
                        }.buttonStyle(.press)
                    }
                    Button { newCol = true } label: {
                        VStack(spacing: 6) {
                            Image(systemName: "plus").font(.system(size: 22, weight: .semibold)).foregroundStyle(theme.tint)
                                .frame(width: 70, height: 70).background(RoundedRectangle(cornerRadius: 19).fill(theme.fill))
                            Text("New").font(.sf(13, .medium)).foregroundStyle(theme.label)
                        }
                    }
                }
                .padding(20)
                if poemID == nil {
                    Text("Write something first, then choose where it belongs.").font(.sf(13).italic()).foregroundStyle(theme.label2)
                }
            }
        }
        .background(theme.bg)
        .alert("New Collection", isPresented: $newCol) {
            TextField("Name", text: $name)
            Button("Cancel", role: .cancel) { name = "" }
            Button("Create") { _ = store.newCollection(name); name = "" }
        } message: { Text("Give your collection a name.") }
    }
}

@MainActor
final class SpeechListener: ObservableObject {
    @Published var transcript = ""
    private let engine = AVAudioEngine()
    private var request: SFSpeechAudioBufferRecognitionRequest?
    private var task: SFSpeechRecognitionTask?
    private var timer: Timer?
    private let demo = "I want a poem about my mother’s kitchen… the radio, the steam, the rain on the tin roof and how it felt like…"

    func start() {
        transcript = ""
        SFSpeechRecognizer.requestAuthorization { status in
            Task { @MainActor in
                guard status == .authorized, let rec = SFSpeechRecognizer(locale: Locale(identifier: "hi-IN")) ?? SFSpeechRecognizer(), rec.isAvailable else { self.simulate(); return }
                do {
                    let session = AVAudioSession.sharedInstance()
                    try session.setCategory(.record, mode: .measurement, options: .duckOthers)
                    try session.setActive(true, options: .notifyOthersOnDeactivation)
                    let req = SFSpeechAudioBufferRecognitionRequest(); req.shouldReportPartialResults = true
                    self.request = req
                    SpeechListener.tap(self.engine.inputNode, req)
                    self.engine.prepare(); try self.engine.start()
                    self.task = SpeechListener.recognize(rec, req) { [weak self] t in self?.transcript = t }
                } catch { self.simulate() }
            }
        }
    }
    nonisolated private static func tap(_ node: AVAudioInputNode, _ req: SFSpeechAudioBufferRecognitionRequest) {
        node.installTap(onBus: 0, bufferSize: 1024, format: node.outputFormat(forBus: 0)) { buf, _ in req.append(buf) }
    }
    nonisolated private static func recognize(_ rec: SFSpeechRecognizer, _ req: SFSpeechAudioBufferRecognitionRequest, _ update: @escaping @MainActor (String) -> Void) -> SFSpeechRecognitionTask {
        rec.recognitionTask(with: req) { result, _ in
            if let t = result?.bestTranscription.formattedString { Task { @MainActor in update(t) } }
        }
    }
    private var simIndex = 0
    private func simulate() {
        simIndex = 0
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 0.045, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.simStep() }
        }
    }
    private func simStep() {
        simIndex += 2
        transcript = String(demo.prefix(simIndex))
        if simIndex >= demo.count { timer?.invalidate() }
    }
    func stop() {
        timer?.invalidate()
        if engine.isRunning { engine.stop(); engine.inputNode.removeTap(onBus: 0) }
        request?.endAudio(); task?.cancel(); task = nil; request = nil
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }
}

struct ListeningOverlay: View {
    let onDone: (String) -> Void
    let onCancel: () -> Void
    @StateObject private var sp = SpeechListener()
    @State private var pulse = false
    var body: some View {
        ZStack {
            Color.black.opacity(0.82).ignoresSafeArea()
            RadialGradient(colors: [Color(hex: "#9B72F2").opacity(0.5), .clear], center: .bottom, startRadius: 10, endRadius: 420).ignoresSafeArea()
            VStack(spacing: 18) {
                Spacer()
                ZStack {
                    ForEach(0..<5) { i in
                        Circle().fill(LinearGradient(colors: [Color(hex: "#FF7A59"), Color(hex: "#F0589A"), Color(hex: "#9B72F2"), Color(hex: "#4C8DFF")], startPoint: .bottomLeading, endPoint: .topTrailing))
                            .frame(width: 90, height: 90).opacity(0.35)
                            .scaleEffect(pulse ? 1 + CGFloat(i) * 0.12 : 0.9)
                            .animation(.easeInOut(duration: 1.2).repeatForever().delay(Double(i) * 0.15), value: pulse)
                    }
                }
                Text("Listening…").font(.sf(22, .semibold)).foregroundStyle(.white)
                Text(sp.transcript).font(.serifItalic(17)).foregroundStyle(.white.opacity(0.9)).multilineTextAlignment(.center).padding(.horizontal, 30).frame(minHeight: 80)
                Text("Speak naturally. Hindi, English or mixed.").font(.sf(13)).foregroundStyle(.white.opacity(0.6))
                Spacer()
                HStack(spacing: 14) {
                    Button("Cancel") { sp.stop(); onCancel() }.buttonStyle(GlassCapsule())
                    Button("Done") { let t = sp.transcript; sp.stop(); onDone(t) }.buttonStyle(GlassCapsule(filled: true))
                }.padding(.bottom, 40)
            }
        }
        .onAppear { pulse = true; sp.start() }
        .onDisappear { sp.stop() }
    }
}

struct GlassCapsule: ButtonStyle {
    var filled = false
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.font(.sf(16, .semibold)).foregroundStyle(filled ? .black : .white)
            .frame(width: 130, height: 48)
            .background(Capsule().fill(filled ? Color.white : Color.white.opacity(0.18)))
            .scaleEffect(configuration.isPressed ? 0.95 : 1)
    }
}
