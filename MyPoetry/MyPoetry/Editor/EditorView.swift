import SwiftUI

struct WritingFormat: Equatable {
    var font = "sans"
    var size: CGFloat = 19
    var lineSpacing: CGFloat = 1.6
    var align: TextAlignment = .leading
    var color = "#342820"
    var underline = false

    func font(_ s: CGFloat? = nil) -> Font {
        let sz = s ?? size
        switch font {
        case "serif": return .system(size: sz, design: .serif)
        case "mono": return .system(size: sz, design: .monospaced)
        default: return .system(size: sz)
        }
    }
}

struct EditorView: View {
    let request: EditorRequest
    @EnvironmentObject var store: Store
    @EnvironmentObject var router: Router
    @EnvironmentObject var toaster: Toaster
    @Environment(\.theme) var theme
    @Environment(\.dismiss) var dismiss

    @State private var poemID: String?
    @State private var title = ""
    @State private var text = ""
    @State private var seed: Poem?
    @State private var dateLine = TimeText.editorDate()
    @State private var fmt = WritingFormat()
    @State private var showFormat = false
    @State private var showSwatches = false
    @State private var sheet: EditorSheet?
    @State private var showCard = false
    @State private var showScheme = false
    @State private var showSyllables = false
    @State private var coWriter = false
    @State private var confirmDiscard = false
    @State private var localToast: String?
    @State private var finishID: String?
    @FocusState private var focus: Field?

    enum Field { case title, body }
    enum EditorSheet: String, Identifiable { case instants, studio, ai, saveTo; var id: String { rawValue } }

    private let swatches = ["#342820", "#76513E", "#B68C70", "#A23B2A", "#2F5D8A", "#3F6B4F", "#6B4A8A", "#1C1C1E"]

    var body: some View {
        ZStack(alignment: .bottom) {
            theme.bg.ignoresSafeArea()
            VStack(spacing: 0) {
                topBar
                Text(dateLine).font(.sf(12)).foregroundStyle(theme.label2).padding(.top, 4)
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 6) {
                        if let seed { inspiration(seed) }
                        TextField("Title", text: $title)
                            .font(.serif(26, .bold)).foregroundStyle(Palette.brown)
                            .focused($focus, equals: .title)
                            .submitLabel(.next)
                            .onSubmit { focus = .body }
                        ZStack(alignment: .topLeading) {
                            if text.isEmpty {
                                Text("Start writing…").font(fmt.font()).foregroundStyle(Color(hex: "#B8A898"))
                                    .padding(.top, 8).padding(.leading, 5)
                                    .frame(maxWidth: .infinity, alignment: fmt.align == .center ? .center : fmt.align == .trailing ? .trailing : .leading)
                                    .allowsHitTesting(false)
                            }
                            TextEditor(text: $text)
                                .font(fmt.font())
                                .foregroundStyle(Color(hex: fmt.color))
                                .underline(fmt.underline)
                                .lineSpacing(fmt.size * (fmt.lineSpacing - 1.15))
                                .multilineTextAlignment(fmt.align)
                                .scrollContentBackground(.hidden)
                                .scrollDisabled(true)
                                .focused($focus, equals: .body)
                                .frame(minHeight: 340)
                        }
                        .padding(.leading, -5)
                        if (showScheme || showSyllables) && !text.isEmpty { MeterPanel(text: text, scheme: showScheme, syllables: showSyllables) }
                    }
                    .padding(.horizontal, 22).padding(.top, 18).padding(.bottom, 180)
                }
                .scrollDismissesKeyboard(.interactively)
            }

            VStack(spacing: 10) {
                if coWriter { CoWriterPanel(onPut: put, onClose: { coWriter = false }).padding(.horizontal, 12) }
                if showSwatches { swatchRow }
                if showFormat { formatBar }
                dock
            }
            .padding(.bottom, 8)
            if showCard {
                CreateCardView(title: title, text: text, poemID: currentPoemID,
                               onBack: { showCard = false },
                               onPosted: { showCard = false; dismiss() })
                    .zIndex(5)
            }

            if let m = localToast {
                Text(m).font(.sf(14, .medium)).foregroundStyle(.white)
                    .padding(.horizontal, 16).padding(.vertical, 10)
                    .background(Capsule().fill(Color(hex: "#2B211B").opacity(0.92)))
                    .padding(.bottom, 110).transition(.opacity)
            }
        }
        .onAppear(perform: load)
        .sheet(item: $sheet) { s in
            Group {
                switch s {
                case .instants: MyInstantsSheet(onPick: { put($0) })
                case .studio: PoetSheet(text: $text, scheme: $showScheme, syllables: $showSyllables, onInsert: insertWord)
                case .ai: AISheet(onUse: { line in if title.trimmingCharacters(in: .whitespaces).isEmpty { title = "Kitchen Rain" }; put(line); coWriter = true })
                case .saveTo: SavePoemSheet(title: title, text: text, poemID: currentPoemID,
                                            onSavedInto: { id, v in poemID = id; toast("Saved as Draft \(v) of “\(store.poem(id)?.displayTitle ?? "Untitled")”") },
                                            onClose: { msg in toaster.show(msg); dismiss() })
                }
            }
            .presentationDetents(s == .ai ? Set<PresentationDetent>([.fraction(0.8), .large]) : s == .saveTo ? Set<PresentationDetent>([.fraction(0.62), .large]) : Set<PresentationDetent>([.medium, .large]))
            .presentationCornerRadius(28)
            .presentationDragIndicator(.hidden)
            .presentationBackgroundInteraction(.enabled(upThrough: .medium))
        }
        .sheet(item: Binding(get: { finishID.map(IDBox.init) }, set: { finishID = $0?.id })) { b in
            FinishSheet(poemID: b.id).presentationDetents([.large]).presentationCornerRadius(28)
        }
        .alert("Delete this poem?", isPresented: $confirmDiscard) {
            Button("Cancel", role: .cancel) {}
            Button("Delete", role: .destructive) { if let id = poemID { store.deletePoem(id) }; dismiss() }
        } message: { Text("This removes the poem and all its versions.") }
    }

    private var topBar: some View {
        HStack {
            Button { close() } label: {
                Image(systemName: "chevron.left").font(.system(size: 18, weight: .semibold)).foregroundStyle(theme.label)
                    .frame(width: 44, height: 44).background(Circle().fill(theme.card)).shadow(color: .black.opacity(0.08), radius: 8, y: 3)
            }.accessibilityLabel("Back (saves a draft)")
            Spacer()
            HStack(spacing: 0) {
                Button {
                    if (title + text).trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { toast("Write something first") }
                    else { focus = nil; sheet = .saveTo }
                } label: {
                    Image("icon_folder").renderingMode(.template).resizable().frame(width: 21, height: 21).frame(width: 46, height: 44)
                }.accessibilityLabel("Save to collection")
                Menu { moreMenu } label: {
                    Image(systemName: "ellipsis").font(.system(size: 18, weight: .bold)).frame(width: 46, height: 44)
                }
            }
            .foregroundStyle(theme.label)
            .background(Capsule().fill(theme.card)).shadow(color: .black.opacity(0.08), radius: 8, y: 3)
            Button { done() } label: {
                Image(systemName: "checkmark").font(.system(size: 18, weight: .heavy)).foregroundStyle(theme.onTint)
                    .frame(width: 44, height: 44).background(Circle().fill(theme.tint))
                    .shadow(color: theme.tint.opacity(0.6), radius: 9, y: 6)
            }.accessibilityLabel("Done, create card")
        }
        .padding(.horizontal, 14).padding(.top, 4)
    }

    @ViewBuilder private var moreMenu: some View {
        Button { withAnimation { showFormat.toggle(); showSwatches = false } } label: { Label("Format", systemImage: "textformat") }
        if let id = currentPoemID, store.versions(store.poem(id)?.work).count > 1 {
            Button { saveNow(); dismiss(); DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { router.push(.versions(id)) } } label: { Label("Versions", systemImage: "clock.arrow.circlepath") }
        }
        if let id = currentPoemID, store.poem(id)?.done == false {
            Button { saveNow(); finishID = id } label: { Label("Mark as Finished", systemImage: "checkmark.seal") }
        }
        Button { saveNow(); toast("Saved as a new version") } label: { Label("Save as Draft", systemImage: "square.and.arrow.down") }
        Button { UIPasteboard.general.string = (title.isEmpty ? "" : title + "\n\n") + text; toast("Copied") } label: { Label("Copy Text", systemImage: "doc.on.doc") }
        ShareLink(item: (title.isEmpty ? "" : title + "\n\n") + text) { Label("Share", systemImage: "square.and.arrow.up") }
        if poemID != nil { Button(role: .destructive) { confirmDiscard = true } label: { Label("Delete Poem", systemImage: "trash") } }
    }

    private var dock: some View {
        HStack(spacing: 12) {
            HStack(spacing: 0) {
                dockButton("instant", label: "Instant") { Image(systemName: "bolt").font(.system(size: 21, weight: .regular)) }
                dockButton("studio", label: "Poet") { Image("icon_studio").renderingMode(.template).resizable().frame(width: 23, height: 23) }
                dockButton("ai", label: "AI") { Image("ai_icon").resizable().frame(width: 25, height: 25) }
            }
            .padding(4)
            .background(Capsule().fill(.ultraThinMaterial).overlay(Capsule().fill(theme.card.opacity(0.7))))
            .overlay(Capsule().strokeBorder(theme.sep))
            .shadow(color: .black.opacity(0.1), radius: 12, y: 6)
            Spacer()
            Button { newPoem() } label: {
                Image(systemName: "square.and.pencil").font(.system(size: 21)).foregroundStyle(theme.tint)
                    .frame(width: 52, height: 52)
                    .background(Circle().fill(.ultraThinMaterial).overlay(Circle().fill(theme.card.opacity(0.7))))
                    .overlay(Circle().strokeBorder(theme.sep)).shadow(color: .black.opacity(0.1), radius: 12, y: 6)
            }.accessibilityLabel("New poem")
        }
        .padding(.horizontal, 16)
    }

    private func dockButton<V: View>(_ key: String, label: String, @ViewBuilder icon: () -> V) -> some View {
        let on = sheet?.rawValue == (key == "instant" ? "instants" : key)
        return Button {
            Haptic.tap(); focus = nil
            sheet = key == "instant" ? .instants : key == "studio" ? .studio : .ai
        } label: {
            icon().foregroundStyle(theme.label).frame(width: 64, height: 44)
                .background(Capsule().fill(on ? theme.tint.opacity(0.13) : .clear))
        }
        .buttonStyle(.press)
        .accessibilityLabel(label)
    }

    private var formatBar: some View {
        HStack(spacing: 2) {
            fmtBtn { Image(systemName: "xmark").font(.system(size: 15, weight: .semibold)) } action: { withAnimation { showFormat = false; showSwatches = false } }
            Divider().frame(height: 22)
            fmtBtn { Text("Aa").font(.sf(16, .semibold)) } action: { fmt.font = fmt.font == "sans" ? "serif" : fmt.font == "serif" ? "mono" : "sans" }
            fmtBtn { Text("A−").font(.sf(15, .semibold)) } action: { fmt.size = max(14, fmt.size - 1) }
            fmtBtn { Text("A+").font(.sf(15, .semibold)) } action: { fmt.size = min(32, fmt.size + 1) }
            fmtBtn { Circle().fill(Color(hex: fmt.color)).frame(width: 18, height: 18).overlay(Circle().strokeBorder(.white, lineWidth: 2)).shadow(radius: 1) } action: { withAnimation { showSwatches.toggle() } }
            fmtBtn { Text("U").font(.sf(16, .semibold)).underline() } action: { fmt.underline.toggle() }
            fmtBtn { Image(systemName: fmt.align == .leading ? "text.alignleft" : fmt.align == .center ? "text.aligncenter" : "text.alignright") } action: {
                fmt.align = fmt.align == .leading ? .center : fmt.align == .center ? .trailing : .leading }
            fmtBtn { Image(systemName: "arrow.up.and.down.text.horizontal") } action: { fmt.lineSpacing = fmt.lineSpacing < 1.5 ? 1.6 : fmt.lineSpacing < 1.9 ? 2.0 : 1.35 }
        }
        .foregroundStyle(theme.label)
        .padding(.horizontal, 8).frame(height: 50)
        .background(Capsule().fill(theme.card)).shadow(color: .black.opacity(0.12), radius: 12, y: 6)
        .padding(.horizontal, 12)
        .transition(.move(edge: .bottom).combined(with: .opacity))
    }
    private func fmtBtn<V: View>(@ViewBuilder _ l: () -> V, action: @escaping () -> Void) -> some View {
        Button { Haptic.tap(); withAnimation { action() } } label: { l().frame(width: 38, height: 40) }.buttonStyle(.plain)
    }
    private var swatchRow: some View {
        HStack(spacing: 10) {
            ForEach(swatches, id: \.self) { c in
                Button { fmt.color = c } label: {
                    Circle().fill(Color(hex: c)).frame(width: 28, height: 28)
                        .overlay(Circle().strokeBorder(fmt.color == c ? theme.tint : .clear, lineWidth: 2).padding(-4))
                }
            }
        }
        .padding(.horizontal, 16).frame(height: 48)
        .background(Capsule().fill(theme.card)).shadow(color: .black.opacity(0.1), radius: 10, y: 5)
        .transition(.scale.combined(with: .opacity))
    }

    private func inspiration(_ p: Poem) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("YOUR INSTANT").font(.sf(11, .semibold)).tracking(0.8).foregroundStyle(Palette.instantOrange)
            ForEach(p.blocks.filter { $0.t == "photo" }) { b in
                StoredImage(name: b.file ?? b.v).frame(height: 150).frame(maxWidth: .infinity)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            }
            Text(p.lines).font(.sf(15).italic()).foregroundStyle(Palette.brown.opacity(0.85))
        }
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 16).fill(Palette.instantOrange.opacity(0.08)))
        .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(Palette.instantOrange.opacity(0.3)))
        .padding(.bottom, 10)
    }

    private var currentPoemID: String? { poemID }

    private func load() {
        poemID = request.poemID
        if let id = request.poemID, let p = store.poem(id) {
            title = p.title == "Untitled" ? "" : p.title
            text = p.lines
            if let v = request.versionID, let d = store.drafts.first(where: { $0.id == v }) {
                text = d.text; if !d.title.isEmpty { title = d.title }
            }
            if p.instant {
                seed = p; poemID = nil; title = ""; text = ""
            }
            if p.done { dateLine = "Editing a finished poem. The current version stays in Versions." }
        } else if let s = request.instantSeedID, let p = store.poem(s) {
            seed = p
        }
        switch request.tool {
        case "instant": sheet = .instants
        case "studio": sheet = .studio
        case "ai": sheet = .ai
        default: if request.poemID == nil { DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { focus = .title } }
        }
    }

    @discardableResult private func saveNow() -> Int? {
        guard let r = store.commit(poemID: poemID, title: title, text: text) else { return nil }
        poemID = r.poemID
        return r.version
    }

    private func close() {
        focus = nil
        if let v = saveNow() { toaster.show("Saved as draft v\(v)") }
        dismiss()
    }
    private func done() {
        focus = nil
        guard !(title + text).trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { toast("Write something first"); return }
        saveNow()
        showCard = true
    }
    private func newPoem() {
        if let v = saveNow() { toast("Saved as draft v\(v)") }
        poemID = nil; title = ""; text = ""; seed = nil; dateLine = TimeText.editorDate(); coWriter = false
        focus = .title
    }

    private func put(_ line: String) {
        if !text.isEmpty && !text.hasSuffix("\n") { text += "\n" }
        text += line
    }
    private func insertWord(_ w: String) {
        if text.isEmpty || text.hasSuffix(" ") || text.hasSuffix("\n") { text += w } else { text += " " + w }
        toast("Added “\(w)”")
    }
    private func toast(_ m: String) {
        withAnimation { localToast = m }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.6) { withAnimation { if localToast == m { localToast = nil } } }
    }
}

enum Meter {
    static func syllables(_ word: String) -> Int {
        var w = word.lowercased().filter { $0.isLetter && $0.isASCII }
        if w.isEmpty { return 0 }
        if w.count <= 3 { return 1 }
        for suf in ["es", "ed", "e"] where w.hasSuffix(suf) {
            let stem = w.dropLast(suf.count)
            if let last = stem.last, !"laeiouy".contains(last) || suf == "ed" { w = String(stem); break }
        }
        if w.hasPrefix("y") { w.removeFirst() }
        var count = 0, run = 0
        for ch in w + "#" {
            if "aeiouy".contains(ch) { run += 1 } else if run > 0 { count += (run + 1) / 2; run = 0 }
        }
        return max(1, count)
    }
    static func rhymeKey(_ word: String) -> String {
        let w = word.lowercased().filter { $0.isLetter && $0.isASCII }
        guard let r = w.range(of: "[aeiouy]+[^aeiouy]*e?$", options: .regularExpression) else { return w }
        return String(w[r])
    }
    struct Row { let text: String; let syl: Int; let words: Int; var letter = "" }
    static func analyze(_ text: String) -> (rows: [Row], scheme: String, rhymes: Bool) {
        let lines = text.components(separatedBy: "\n").map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
        var map: [String: String] = [:], n = 0
        var rows: [Row] = []
        for l in lines {
            let ws = l.split(separator: " ").map(String.init)
            let key = rhymeKey(ws.last ?? "")
            if map[key] == nil { map[key] = String(Character(UnicodeScalar(65 + (n % 26))!)); n += 1 }
            rows.append(Row(text: l, syl: ws.reduce(0) { $0 + syllables($1) }, words: ws.count, letter: map[key]!))
        }
        return (rows, rows.map(\.letter).joined(), Set(rows.map { rhymeKey($0.text.split(separator: " ").last.map(String.init) ?? "") }).count < rows.count)
    }
}

struct MeterPanel: View {
    let text: String
    let scheme: Bool
    let syllables: Bool
    @Environment(\.theme) var theme
    var body: some View {
        let a = Meter.analyze(text)
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 16) {
                stat("\(a.rows.count)", "lines"); stat("\(a.rows.reduce(0) { $0 + $1.words })", "words")
                stat("\(a.rows.reduce(0) { $0 + $1.syl })", "syllables")
                stat(a.rows.count > 1 && a.rhymes ? a.scheme : "—", "rhyme")
            }
            ForEach(Array(a.rows.enumerated()), id: \.offset) { _, r in
                HStack(spacing: 10) {
                    if scheme { Text(r.letter).font(.sf(12, .bold)).foregroundStyle(theme.tint).frame(width: 22, height: 22).background(Circle().fill(theme.tint.opacity(0.12))) }
                    Text(r.text).font(.sf(13)).foregroundStyle(theme.label2).lineLimit(1)
                    Spacer()
                    if syllables { Text("\(r.syl) syl").font(.sf(12, .medium)).foregroundStyle(theme.label2) }
                }
            }
            Text("Counts are estimates and work best for English.").font(.sf(11)).foregroundStyle(theme.label2.opacity(0.8))
        }
        .padding(14)
        .background(RoundedRectangle(cornerRadius: 16).fill(theme.fill.opacity(0.6)))
    }
    private func stat(_ v: String, _ l: String) -> some View {
        VStack(spacing: 0) { Text(v).font(.sf(16, .bold)).foregroundStyle(theme.label).lineLimit(1); Text(l).font(.sf(11)).foregroundStyle(theme.label2) }
    }
}
