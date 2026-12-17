import SwiftUI
struct CollectionPageView: View {
    let collection: String
    @EnvironmentObject var store: Store
    @EnvironmentObject var router: Router
    @EnvironmentObject var toaster: Toaster
    @Environment(\.theme) var theme
    @Environment(\.dismiss) var dismiss
    @State private var tab: String?
    @State private var name = ""
    @State private var rename = false
    @State private var confirmDelete = false
    @State private var newName = ""
    @State private var reader: ReaderStart?

    struct ReaderStart: Identifiable { let id = UUID(); let ids: [String]; let index: Int }
    static let cardScenes = ["dusk", "rose", "sea", "night", "leaf", "boats", "rain"]

    var body: some View {
        let col = name.isEmpty ? collection : name
        let list = store.poemsIn(col)
        let fin = list.filter(\.done)
        let dr = list.filter { !$0.done }
        let current = tab ?? ((fin.isEmpty && !dr.isEmpty) ? "Unfinished" : "Finished")

        VStack(spacing: 0) {
            HStack(spacing: 14) {
                BackButton { dismiss() }
                Text(col).font(.sf(30, .bold)).tracking(-0.5).foregroundStyle(Palette.ink).lineLimit(1)
                Spacer(minLength: 8)
                Menu {
                    Button { newName = col; rename = true } label: { Label("Rename", systemImage: "pencil") }
                    Button(role: .destructive) { confirmDelete = true } label: { Label("Delete", systemImage: "trash") }
                } label: {
                    Image(systemName: "ellipsis").font(.system(size: 16, weight: .bold)).foregroundStyle(theme.label)
                        .frame(width: 40, height: 40).background(Circle().fill(theme.fill))
                }
            }
            .padding(.horizontal, 16).padding(.top, 6).padding(.bottom, 8)

            if list.isEmpty {
                Text("Nothing here yet. Open a poem you’ve written, tap Done and choose \(col).").emptyStyle().padding(.horizontal, 30)
                Spacer()
            } else {
                Segmented(items: ["Finished", "Unfinished"], selection: Binding(get: { current }, set: { tab = $0 }), height: 40)
                    .padding(.horizontal, 20).padding(.bottom, 10)

                ScrollView(showsIndicators: false) {
                    let shown = current == "Finished" ? fin : dr
                    if shown.isEmpty {
                        Text(current == "Finished" ? "No finished poems yet." : "No unfinished poems yet.").emptyStyle()
                    }
                    LazyVStack(spacing: 12) {
                        ForEach(Array(shown.enumerated()), id: \.element.id) { k, p in
                            if current == "Finished" {
                                FinishedCard(poem: p, scene: "scene_" + Self.cardScenes[k % Self.cardScenes.count]) {
                                    reader = ReaderStart(ids: fin.map(\.id), index: k)
                                }
                            } else {
                                UnfinishedCard(poem: p) { router.openEditor(poem: p.id) }
                            }
                        }
                    }
                    .padding(.horizontal, 20).padding(.bottom, 120)
                }
            }
        }
        .background(theme.bg)
        .onAppear { if name.isEmpty { name = collection } }
        .fullScreenCover(item: $reader) { r in
            PoemPageReader(ids: r.ids, start: r.index)
        }
        .alert("Rename Collection", isPresented: $rename) {
            TextField("Name", text: $newName)
            Button("Cancel", role: .cancel) {}
            Button("Save") {
                store.renameCollection(col, to: newName)
                name = newName.trimmingCharacters(in: .whitespaces)
                toaster.show("Renamed to \(name)")
            }
        } message: { Text("Enter a new name for this collection.") }
        .alert("Delete “\(col)”?", isPresented: $confirmDelete) {
            Button("Cancel", role: .cancel) {}
            Button("Delete", role: .destructive) { store.deleteCollection(col); dismiss(); toaster.show("Collection deleted") }
        } message: { Text("Your poems stay in Drafts. Only this collection is removed.") }
    }
}
func agoShortText(_ d: Date) -> String {
    let m = Int(Date().timeIntervalSince(d) / 60)
    if m < 1 { return "Just now" }
    if m < 60 { return "\(m)m ago" }
    let h = m / 60; if h < 24 { return "\(h)h ago" }
    let days = h / 24; if days < 7 { return "\(days)d ago" }
    return TimeText.dayMonth(d)
}

private func excerpt(_ lines: String, firstStanzaOnly: Bool) -> String {
    let src = firstStanzaOnly ? (lines.components(separatedBy: "\n\n").first ?? lines) : lines
    return src.components(separatedBy: "\n").filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }.joined(separator: "\n")
}

struct CardMoreButton: View {
    let poem: Poem
    var light: Bool
    @EnvironmentObject var store: Store
    @EnvironmentObject var router: Router
    @Environment(\.theme) var theme
    var body: some View {
        Menu {
            Button { router.push(.versions(poem.id)) } label: {
                Label("Drafts  \(max(1, store.versions(poem.work).count))", systemImage: "square.on.square")
            }
            Button { store.togglePin(poem.id) } label: { Label(poem.top ? "Remove bookmark" : "Bookmark", systemImage: poem.top ? "bookmark.slash" : "bookmark") }
        } label: {
            Image(systemName: "ellipsis").font(.system(size: 14, weight: .bold))
                .foregroundStyle(light ? Color.white : Color(hex: "#5A4537"))
                .frame(width: 32, height: 32)
                .background(Circle().fill(light ? Color.white.opacity(0.22) : theme.fill))
        }
    }
}

struct FinishedCard: View {
    let poem: Poem
    let scene: String
    let open: () -> Void
    var body: some View {
        ZStack(alignment: .topLeading) {
            SceneImage(name: scene)
            LinearGradient(stops: [.init(color: Color(hex: "#0E0A14").opacity(0.12), location: 0),
                                   .init(color: Color(hex: "#0E0A14").opacity(0.30), location: 0.55),
                                   .init(color: Color(hex: "#0E0A14").opacity(0.50), location: 1)], startPoint: .top, endPoint: .bottom)
            VStack(alignment: .leading, spacing: 0) {
                Text(poem.displayTitle).font(.sf(19, .bold)).tracking(-0.2).foregroundStyle(.white).lineLimit(1)
                    .shadow(color: .black.opacity(0.35), radius: 4, y: 1).padding(.trailing, 40)
                Text(excerpt(poem.lines, firstStanzaOnly: true))
                    .font(.serifItalic(16.5)).lineSpacing(4).foregroundStyle(.white.opacity(0.93))
                    .lineLimit(4).shadow(color: .black.opacity(0.4), radius: 4, y: 1)
                    .padding(.top, 8)
                Spacer(minLength: 8)
                Text(agoShortText(poem.ts)).font(.sf(13)).foregroundStyle(.white.opacity(0.72))
            }
            .padding(.horizontal, 18).padding(.top, 18).padding(.bottom, 15)
            CardMoreButton(poem: poem, light: true)
                .frame(maxWidth: .infinity, alignment: .topTrailing).padding(10)
        }
        .frame(height: 196)
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .shadow(color: Color(hex: "#1E1410").opacity(0.4), radius: 11, y: 10)
        .contentShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .onTapGesture { Haptic.tap(); open() }
    }
}

struct UnfinishedCard: View {
    let poem: Poem
    let open: () -> Void
    var body: some View {
        ZStack(alignment: .topLeading) {
            Color.white
            VStack(alignment: .leading, spacing: 0) {
                Text(poem.displayTitle).font(.sf(19, .bold)).tracking(-0.2).foregroundStyle(Color(hex: "#2B211B")).lineLimit(1).padding(.trailing, 40)
                Text(excerpt(poem.lines, firstStanzaOnly: false) + (poem.lines.components(separatedBy: "\n").filter { !$0.isEmpty }.count > 4 ? "…" : ""))
                    .font(.serifItalic(16.5)).lineSpacing(4).foregroundStyle(Color(hex: "#5A4537"))
                    .lineLimit(4).padding(.top, 8)
                Spacer(minLength: 8)
                Text(agoShortText(poem.ts)).font(.sf(13)).foregroundStyle(Color(hex: "#9A8778"))
            }
            .padding(.horizontal, 18).padding(.top, 18).padding(.bottom, 15)
            CardMoreButton(poem: poem, light: false)
                .frame(maxWidth: .infinity, alignment: .topTrailing).padding(10)
        }
        .frame(height: 196)
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous).strokeBorder(Color(hex: "#342820").opacity(0.07)))
        .shadow(color: Color(hex: "#342820").opacity(0.18), radius: 11, y: 10)
        .contentShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .onTapGesture { Haptic.tap(); open() }
    }
}

struct PoemPageReader: View {
    let ids: [String]
    let start: Int
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) var dismiss
    @State private var position: Int?

    var body: some View {
        ZStack(alignment: .topLeading) {
            Color.black.ignoresSafeArea()
            ScrollView(.horizontal, showsIndicators: false) {
                LazyHStack(spacing: 0) {
                    ForEach(Array(ids.enumerated()), id: \.offset) { k, id in
                        if let p = store.poem(id) {
                            ReaderPoemPage(poem: p, scene: "scene_" + CollectionPageView.cardScenes[k % CollectionPageView.cardScenes.count])
                                .containerRelativeFrame([.horizontal, .vertical])
                                .scrollTransition(.interactive, axis: .horizontal) { content, phase in
                                    content
                                        // the page being left stays where it is and folds away around its left edge
                                        .offset(x: phase.value < 0 ? -phase.value * UIScreen.main.bounds.width : 0)
                                        .rotation3DEffect(.degrees(phase.value < 0 ? phase.value * 104 : 0), axis: (x: 0, y: 1, z: 0), anchor: .leading, perspective: 0.5)
                                        .opacity(phase.value < 0 ? 1 + phase.value * 0.7 : 1)
                                        .brightness(phase.value > 0 ? -phase.value * 0.35 : 0)
                                }
                                .id(k)
                        }
                    }
                }
                .scrollTargetLayout()
            }
            .scrollTargetBehavior(.paging)
            .scrollPosition(id: $position)
            .ignoresSafeArea()

            Button { dismiss() } label: {
                Image(systemName: "chevron.left").font(.system(size: 17, weight: .bold)).foregroundStyle(.white)
                    .frame(width: 38, height: 38).background(Circle().fill(.white.opacity(0.22)))
            }
            .padding(.leading, 20).padding(.top, 8)
            .accessibilityLabel("Back")
        }
        .onAppear { position = start }
        .statusBarHidden(false)
    }
}

struct ReaderPoemPage: View {
    let poem: Poem
    let scene: String
    var body: some View {
        ZStack {
            SceneImage(name: scene)
            LinearGradient(stops: [.init(color: Color(hex: "#0E0A14").opacity(0.5), location: 0),
                                   .init(color: Color(hex: "#0E0A14").opacity(0.28), location: 0.35),
                                   .init(color: Color(hex: "#0E0A14").opacity(0.55), location: 1)], startPoint: .top, endPoint: .bottom)
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 0) {
                    Text(poem.displayTitle).font(.serif(30, .bold)).foregroundStyle(.white)
                        .shadow(color: .black.opacity(0.4), radius: 7, y: 2)
                    Text(poem.lines).font(.serifItalic(21)).lineSpacing(14).foregroundStyle(.white.opacity(0.95))
                        .shadow(color: .black.opacity(0.45), radius: 5, y: 1)
                        .padding(.top, 22)
                    Text(agoShortText(poem.ts)).font(.sf(13, .medium)).foregroundStyle(.white.opacity(0.72)).padding(.top, 26)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 30).padding(.top, 104).padding(.bottom, 70)
            }
        }
        .clipped()
    }
}
