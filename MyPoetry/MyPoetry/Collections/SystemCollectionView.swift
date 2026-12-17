import SwiftUI
struct SystemCollectionView: View {
    let collection: String
    @EnvironmentObject var store: Store
    @EnvironmentObject var router: Router
    @EnvironmentObject var toaster: Toaster
    @Environment(\.theme) var theme
    @State private var word = ""
    @State private var note = ""

    var body: some View {
        VStack(spacing: 0) {
            ScreenHeader(collection == "Instant" ? "Instants" : "My Words")
            ScrollView(showsIndicators: false) {
                VStack(spacing: 14) {
                    if collection == "Instant" { instants } else { myWords }
                }
                .padding(.horizontal, 16).padding(.top, 8).padding(.bottom, 120)
            }
            .scrollDismissesKeyboard(.interactively)
        }
        .background(theme.bg)
    }

    @ViewBuilder private var instants: some View {
        let l = store.instants
        VStack(alignment: .leading, spacing: 12) {
            HStack { Text("Captured ideas").font(.sf(17, .semibold)); Spacer(); Text("\(l.count)").font(.sf(13)).foregroundStyle(theme.label2) }
            if l.isEmpty {
                Text("No Instants yet.\nUse Capture an idea on Home to keep a thought for later.").emptyStyle()
            }
            ForEach(l) { p in InstantRowCard(poem: p) }
        }
    }

    @ViewBuilder private var myWords: some View {
        VStack(alignment: .leading, spacing: 8) {
            TextField("Write a word or a line you love…", text: $word, axis: .vertical)
                .lineLimit(2...4).font(.serifItalic(17))
            Divider()
            TextField("Meaning or a note (optional)", text: $note).font(.sf(14))
            HStack {
                Text("A free space, just for you").font(.sf(12)).foregroundStyle(theme.label2)
                Spacer()
                Button("Save") {
                    if store.addMyWord(word, note: note) { word = ""; note = ""; toaster.show("Saved to My Words") }
                }
                .font(.sf(14, .semibold)).foregroundStyle(theme.onTint)
                .padding(.horizontal, 16).frame(height: 32).background(Capsule().fill(theme.tint))
            }
        }
        .padding(14)
        .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(theme.card))
        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(theme.sep))

        VStack(alignment: .leading, spacing: 12) {
            if store.myWords.isEmpty {
                Text("Nothing here yet.\nKeep any word or line you find out there, and use it later in a poem.").emptyStyle()
            } else {
                HStack { Text("Your words").font(.sf(17, .semibold)); Spacer(); Text("\(store.myWords.count)").font(.sf(13)).foregroundStyle(theme.label2) }
                ForEach(store.myWords) { w in
                    VStack(alignment: .leading, spacing: 6) {
                        Text(w.t).font(.serifItalic(17)).foregroundStyle(Palette.brown)
                        if !w.note.isEmpty { Text(w.note).font(.sf(13)).foregroundStyle(theme.label2) }
                        HStack {
                            Text(TimeText.rel(w.ts)).font(.sf(12)).foregroundStyle(Palette.gray)
                            Spacer()
                            Button("Remove") { store.myWords.removeAll { $0.id == w.id }; toaster.show("Removed") }
                                .font(.sf(13, .medium)).foregroundStyle(theme.tint)
                                .padding(.horizontal, 12).frame(height: 28)
                                .overlay(Capsule().strokeBorder(theme.sep))
                        }
                    }
                    .padding(14)
                    .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(theme.card))
                    .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(Palette.instantOrange.opacity(0.35)))
                }
            }
        }
    }
}
struct InstantRowCard: View {
    let poem: Poem
    @EnvironmentObject var router: Router
    @Environment(\.theme) var theme
    var body: some View {
        let blocks = poem.blocks.isEmpty ? [InstantBlock(t: "text", v: poem.lines)] : poem.blocks
        Button { router.instant = InstantRequest(poemID: poem.id) } label: {
            VStack(alignment: .leading, spacing: 10) {
                ForEach(blocks) { b in
                    switch b.t {
                    case "photo":
                        StoredImage(name: b.file ?? b.v).frame(height: 124).frame(maxWidth: .infinity)
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    case "voice":
                        HStack(spacing: 6) {
                            Image(systemName: "play.fill").font(.system(size: 9)).foregroundStyle(.white)
                                .frame(width: 20, height: 20).background(Circle().fill(Palette.instantOrange))
                            Text(String(format: "%d:%02d", Int(b.sec) / 60, Int(b.sec) % 60)).font(.sf(13)).foregroundStyle(theme.label)
                            if !b.v.isEmpty { Text("· " + b.v).font(.serifItalic(12)).foregroundStyle(theme.label2).lineLimit(1) }
                        }
                        .padding(8).frame(maxWidth: .infinity, alignment: .leading)
                        .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(theme.sep))
                    default:
                        if !b.v.trimmingCharacters(in: .whitespaces).isEmpty {
                            Text(b.v).font(.sf(15).italic()).foregroundStyle(Palette.brown).multilineTextAlignment(.leading)
                        }
                    }
                }
                HStack {
                    Text(TimeText.rel(poem.ts)).font(.sf(12)).foregroundStyle(Palette.gray)
                    Spacer()
                    Button("Make a poem") { router.openEditor(seed: poem.id) }
                        .font(.sf(13, .medium)).foregroundStyle(theme.label)
                        .padding(.horizontal, 12).frame(height: 30)
                        .overlay(Capsule().strokeBorder(theme.sep))
                }
            }
            .padding(14)
            .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(theme.card))
            .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(Palette.instantOrange.opacity(0.35), lineWidth: 1.5))
            .shadow(color: Palette.instantOrange.opacity(0.12), radius: 8, y: 4)
        }
        .buttonStyle(PressStyle(scale: 0.98))
    }
}
