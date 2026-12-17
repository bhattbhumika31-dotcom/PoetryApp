import SwiftUI
struct BookView: View {
    let collection: String
    @EnvironmentObject var store: Store
    @EnvironmentObject var router: Router
    @EnvironmentObject var toaster: Toaster
    @Environment(\.theme) var theme
    @Environment(\.dismiss) var dismiss
    @State private var page = 0
    @State private var coverOpen = false
    @State private var coverGone = false
    @State private var rename = false
    @State private var confirmDelete = false
    @State private var newName = ""
    @State private var name: String = ""

    private static let ribbonColors = ["#A23B2A", "#C49A5A", "#7A4A43", "#B5714F", "#8E3B3B"]

    var body: some View {
        let col = name.isEmpty ? collection : name
        let (fin, dr) = store.bookPages(col)
        let list = fin + dr
        let tone = store.toneOf(col)
        VStack(spacing: 0) {
            ZStack {
                Text(col).font(.sf(17, .semibold)).foregroundStyle(theme.label)
                HStack {
                    BackButton { dismiss() }
                    Spacer()
                    Menu {
                        Button { newName = col; rename = true } label: { Label("Rename", systemImage: "pencil") }
                        Button(role: .destructive) { confirmDelete = true } label: { Label("Delete Collection", systemImage: "trash") }
                    } label: {
                        Image(systemName: "ellipsis").font(.system(size: 17, weight: .bold)).foregroundStyle(theme.label)
                            .frame(width: 40, height: 40).background(Circle().fill(theme.fill))
                    }
                }
            }
            .padding(.horizontal, 16).padding(.top, 6)
            ZStack(alignment: .top) {
                RoundedRectangle(cornerRadius: 10, style: .continuous).fill(tone.bg)
                    .shadow(color: .black.opacity(0.22), radius: 14, y: 10)
                TabView(selection: $page) {
                    ContentsPage(collection: col, finished: fin, drafts: dr) { k in withAnimation { page = k } }
                        .tag(0)
                    ForEach(Array(list.enumerated()), id: \.element.id) { k, p in
                        PoemPage(poem: p, number: k + 1, collection: col).tag(k + 1)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
                .background(Palette.paperPage)
                .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                .padding(.leading, 5).padding(.trailing, 7).padding(.vertical, 5)
                GeometryReader { g in
                    let marks = list.enumerated().filter { $0.element.top }
                    ForEach(Array(marks.enumerated()), id: \.element.element.id) { j, m in
                        let n = list.count
                        let left = 0.08 + (n > 1 ? Double(m.offset) / Double(n - 1) * 0.66 : 0)
                        Button { withAnimation { page = m.offset + 1 } } label: {
                            Ribbon(color: Color(hex: Self.ribbonColors[j % Self.ribbonColors.count]), number: m.offset + 1, active: page == m.offset + 1)
                        }
                        .buttonStyle(.plain)
                        .position(x: g.size.width * left + 9, y: page == m.offset + 1 ? 24 : 20)
                    }
                }
                .frame(height: 56).offset(y: -12)

                if !coverGone {
                    BookCover(title: col, art: store.artOf(col), tone: tone)
                        .rotation3DEffect(.degrees(coverOpen ? -100 : 0), axis: (x: 0, y: 1, z: 0), anchor: .leading, perspective: 0.6)
                        .opacity(coverOpen ? 0 : 1)
                }
            }
            .padding(.horizontal, 12).padding(.top, 14)
            HStack(spacing: 20) {
                navButton("chevron.left", disabled: page == 0) { withAnimation { page = max(0, page - 1) } }
                Text(page == 0 ? "Contents" : "Page \(page) of \(list.count)")
                    .font(.sf(13, .medium)).foregroundStyle(theme.label2).frame(minWidth: 96)
                navButton("chevron.right", disabled: page >= list.count) { withAnimation { page = min(list.count, page + 1) } }
            }
            .padding(.top, 12).padding(.bottom, 96)
        }
        .background(theme.bg)
        .onAppear {
            name = collection
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                withAnimation(.easeInOut(duration: 0.85)) { coverOpen = true }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.9) { coverGone = true }
            }
        }
        .alert("Rename Collection", isPresented: $rename) {
            TextField("Name", text: $newName)
            Button("Cancel", role: .cancel) {}
            Button("Save") { store.renameCollection(col, to: newName); name = newName.trimmingCharacters(in: .whitespaces); toaster.show("Renamed to \(name)") }
        } message: { Text("Enter a new name for this collection.") }
        .alert("Delete “\(col)”?", isPresented: $confirmDelete) {
            Button("Cancel", role: .cancel) {}
            Button("Delete", role: .destructive) { store.deleteCollection(col); dismiss(); toaster.show("Collection deleted") }
        } message: { Text("Your poems stay in Drafts. Only this collection is removed.") }
    }

    private func navButton(_ s: String, disabled: Bool, _ a: @escaping () -> Void) -> some View {
        Button { Haptic.tap(); a() } label: {
            Image(systemName: s).font(.system(size: 15, weight: .bold)).foregroundStyle(theme.tint)
                .frame(width: 38, height: 38).background(Circle().fill(theme.fill))
        }
        .disabled(disabled).opacity(disabled ? 0.35 : 1)
    }
}

struct BookCover: View {
    let title: String
    let art: String
    let tone: (bg: Color, ink: Color, foil: Color)
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 10, style: .continuous).fill(tone.bg)
            RoundedRectangle(cornerRadius: 6, style: .continuous).strokeBorder(tone.foil.opacity(0.7), lineWidth: 1.5).padding(14)
            VStack(spacing: 18) {
                CollectionArt(art: art).foregroundStyle(tone.foil).frame(width: 110, height: 110)
                Text(title).font(.serif(34, .bold)).foregroundStyle(tone.ink)
            }
        }
    }
}

struct Ribbon: View {
    let color: Color
    let number: Int
    var active = false
    var body: some View {
        ZStack(alignment: .bottom) {
            RibbonShape()
                .fill(LinearGradient(colors: [color.opacity(0.75), color, color.opacity(0.85), color.opacity(0.7)], startPoint: .leading, endPoint: .trailing))
                .frame(width: 18, height: active ? 50 : 42)
                .shadow(color: .black.opacity(0.25), radius: 2, y: 2)
            Text("\(number)").font(.sf(8, .bold)).foregroundStyle(.white).padding(.bottom, 11)
        }
    }
}

struct RibbonShape: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: r.minX + 1, y: r.minY))
        p.addLine(to: CGPoint(x: r.maxX - 1, y: r.minY))
        p.addLine(to: CGPoint(x: r.maxX, y: r.maxY))
        p.addLine(to: CGPoint(x: r.midX, y: r.maxY - 6))
        p.addLine(to: CGPoint(x: r.minX, y: r.maxY))
        p.closeSubpath()
        return p
    }
}

struct ContentsPage: View {
    let collection: String
    let finished: [Poem]
    let drafts: [Poem]
    let go: (Int) -> Void
    @EnvironmentObject var store: Store
    var body: some View {
        let ink = Color(hex: "#342820")
        let tone = store.toneOf(collection)
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(kicker).font(.serifItalic(13)).foregroundStyle(ink.opacity(0.6))
                        Text(collection).font(.serif(30, .bold)).foregroundStyle(ink)
                        if let d = store.colMeta[collection]?.d {
                            Text(d).font(.serifItalic(15)).foregroundStyle(ink.opacity(0.72)).lineSpacing(3)
                        }
                    }
                    Spacer()
                    CollectionArt(art: store.artOf(collection)).foregroundStyle(tone.bg.opacity(0.55)).frame(width: 56, height: 56)
                }
                Text("❦").font(.serif(16)).foregroundStyle(tone.bg.opacity(0.8)).padding(.vertical, 14)
                if finished.isEmpty && drafts.isEmpty {
                    Text("This book is still blank. Open a poem, tap Done, and choose \(collection) to add it here.")
                        .font(.serifItalic(15)).foregroundStyle(ink.opacity(0.6))
                }
                section("Finished Poems", "Complete and ready to share", finished, offset: 0)
                section("Drafts", "Still being written", drafts, offset: finished.count)
            }
            .padding(.horizontal, 26).padding(.top, 40).padding(.bottom, 30)
        }
    }
    private var kicker: String {
        if finished.isEmpty && drafts.isEmpty { return "A new collection" }
        var parts: [String] = []
        if !finished.isEmpty { parts.append("\(finished.count) finished") }
        if !drafts.isEmpty { parts.append("\(drafts.count) \(drafts.count == 1 ? "draft" : "drafts")") }
        return parts.joined(separator: " and ")
    }
    @ViewBuilder private func section(_ h: String, _ note: String, _ list: [Poem], offset: Int) -> some View {
        if !list.isEmpty {
            let ink = Color(hex: "#342820")
            HStack(alignment: .firstTextBaseline) {
                Text(h).font(.sf(13, .semibold)).foregroundStyle(ink)
                Spacer()
                Text(note).font(.serifItalic(11)).foregroundStyle(ink.opacity(0.55))
            }.padding(.top, 10).padding(.bottom, 6)
            ForEach(Array(list.enumerated()), id: \.element.id) { k, p in
                Button { go(offset + k + 1) } label: {
                    HStack(alignment: .lastTextBaseline, spacing: 6) {
                        Text(p.displayTitle).font(.serif(15)).foregroundStyle(ink).lineLimit(1)
                        DottedLeader().frame(height: 1).padding(.bottom, 4)
                        if p.top { Image(systemName: "bookmark.fill").font(.system(size: 9)).foregroundStyle(Color(hex: "#A23B2A")) }
                        Text("\(offset + k + 1)").font(.serif(12)).foregroundStyle(ink.opacity(0.6))
                    }
                    .padding(.vertical, 8)
                }.buttonStyle(.plain)
            }
        }
    }
}

struct DottedLeader: View {
    var body: some View {
        GeometryReader { g in
            Path { p in p.move(to: .zero); p.addLine(to: CGPoint(x: g.size.width, y: 0)) }
                .stroke(Color(hex: "#342820").opacity(0.3), style: StrokeStyle(lineWidth: 0.8, dash: [1, 3]))
        }
    }
}

struct PoemPage: View {
    let poem: Poem
    let number: Int
    let collection: String
    @EnvironmentObject var store: Store
    @EnvironmentObject var router: Router
    @EnvironmentObject var toaster: Toaster
    var body: some View {
        let ink = Color(hex: "#342820")
        let tone = store.toneOf(collection)
        let nv = max(1, store.versions(poem.work).count)
        ZStack(alignment: .bottomTrailing) {
            CollectionArt(art: store.artOf(collection)).foregroundStyle(tone.bg.opacity(0.1)).frame(width: 130, height: 130).offset(x: 10, y: -40)
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 0) {
                    HStack {
                        Text(poem.done ? "Finished Poems" : "Drafts").font(.serifItalic(11)).foregroundStyle(ink.opacity(0.5))
                        Spacer()
                        HStack(spacing: 8) {
                            pageTool("clock.arrow.circlepath", badge: nv > 1 ? nv : nil) { router.push(.versions(poem.id)) }
                            pageTool("pencil") { router.openEditor(poem: poem.id) }
                        }
                        Button {
                            store.togglePin(poem.id)
                            toaster.show(store.poem(poem.id)?.top == true ? "Bookmarked" : "Bookmark removed")
                        } label: {
                            Image(systemName: poem.top ? "bookmark.fill" : "bookmark").font(.system(size: 15))
                                .foregroundStyle(poem.top ? Color(hex: "#A23B2A") : ink.opacity(0.35))
                                .frame(width: 30, height: 30)
                        }.padding(.leading, 4)
                    }
                    Text(poem.displayTitle).font(.serif(26, .bold)).foregroundStyle(ink).padding(.top, 14)
                    HStack(spacing: 10) {
                        StatusLabel(done: poem.done)
                        Text("Edited \(TimeText.rel(store.lastEdited(poem)))").font(.sf(12)).foregroundStyle(ink.opacity(0.55))
                    }.padding(.top, 6)
                    HStack(spacing: 10) {
                        Rectangle().fill(ink.opacity(0.12)).frame(height: 0.8)
                        CollectionArt(art: store.artOf(collection)).foregroundStyle(tone.bg.opacity(0.45)).frame(width: 16, height: 16)
                        Rectangle().fill(ink.opacity(0.12)).frame(height: 0.8)
                    }.padding(.vertical, 18)
                    Text(poem.lines).font(.serif(17)).lineSpacing(8).foregroundStyle(ink)
                        .fixedSize(horizontal: false, vertical: true)
                    if poem.done {
                        HStack(spacing: 8) {
                            Spacer()
                            Text(store.author.components(separatedBy: " ").first ?? "").font(.custom("SnellRoundhand-Bold", size: 24)).foregroundStyle(ink.opacity(0.75))
                            Text("❦").foregroundStyle(tone.bg.opacity(0.7))
                        }.padding(.top, 26)
                    } else {
                        VStack(alignment: .leading, spacing: 12) {
                            Button { router.openEditor(poem: poem.id) } label: { Label("Continue Writing", systemImage: "pencil") }
                                .buttonStyle(PrimaryButton())
                            Button { router.finishPoemID = poem.id } label: {
                                Label("Mark as Finished", systemImage: "checkmark").font(.sf(15, .semibold)).foregroundStyle(Palette.finished)
                            }
                        }.padding(.top, 26)
                    }
                    Text("\(number)").font(.serif(12)).foregroundStyle(ink.opacity(0.45)).frame(maxWidth: .infinity).padding(.top, 30)
                }
                .padding(.horizontal, 26).padding(.top, 34).padding(.bottom, 24)
            }
        }
    }
    private func pageTool(_ s: String, badge: Int? = nil, _ a: @escaping () -> Void) -> some View {
        Button { Haptic.tap(); a() } label: {
            Image(systemName: s).font(.system(size: 14, weight: .semibold)).foregroundStyle(Color(hex: "#342820").opacity(0.7))
                .frame(width: 30, height: 30).background(Circle().fill(Color(hex: "#342820").opacity(0.07)))
                .overlay(alignment: .topTrailing) {
                    if let badge {
                        Text("\(badge)").font(.sf(9, .bold)).foregroundStyle(.white)
                            .frame(width: 15, height: 15).background(Circle().fill(Color(hex: "#342820")))
                            .offset(x: 4, y: -4)
                    }
                }
        }.buttonStyle(.plain)
    }
}
