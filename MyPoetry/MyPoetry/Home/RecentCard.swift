import SwiftUI
struct RecentCard: View {
    let poem: Poem
    @EnvironmentObject var store: Store
    @EnvironmentObject var router: Router
    @Environment(\.theme) var theme

    var body: some View {
        let vers = store.versions(poem.work).count
        let excerpt = poem.lines.split(separator: "\n").map(String.init).filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }.prefix(2).joined(separator: "\n")
        Button { open() } label: {
            HStack(alignment: .center, spacing: 14) {
                ZStack(alignment: .bottomLeading) {
                    SceneImage(name: store.sceneKey(poem), blur: poem.done ? 0 : 7)
                    if !poem.done { LinearGradient(colors: [.white.opacity(0.28), .white.opacity(0.08)], startPoint: .top, endPoint: .bottom) }
                    mark.padding(8)
                }
                .frame(width: 92, height: 108)
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))

                VStack(alignment: .leading, spacing: 6) {
                    Text(poem.displayTitle).font(.sf(17, .semibold)).foregroundStyle(Color(hex: "#1C1C1E")).lineLimit(1)
                    Text(excerpt)
                        .font(.serifItalic(15)).lineSpacing(3)
                        .foregroundStyle(poem.done ? Color(hex: "#5A4537") : Color(hex: "#5A4537").opacity(0.72))
                        .lineLimit(2)
                        .blur(radius: poem.done ? 0 : 0.35)
                    HStack(spacing: 8) {
                        if let c = poem.collectionTag {
                            let pop = store.popOf(c)
                            TagPill(text: c, color: pop.c, bg: pop.t)
                        }
                        StatusLabel(done: poem.done, versions: vers)
                        Text(TimeText.rel(store.lastEdited(poem))).font(.sf(13)).foregroundStyle(Palette.gray).lineLimit(1)
                    }
                    .padding(.top, 2)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(10)
            .padding(.trailing, 6)
            .background(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(poem.done ? Color.white : Color(hex: "#FFFDF9").opacity(0.55))
                    .background(poem.done ? nil : BlurView().clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous)))
            )
            .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).strokeBorder(Color(hex: "#342820").opacity(0.06)))
            .overlay(alignment: .topTrailing) { dogEar }
            .shadow(color: Color(hex: "#342820").opacity(poem.done ? 0.14 : 0.10), radius: 12, y: 8)
        }
        .buttonStyle(PressStyle(scale: 0.98))
        .contextMenu {
            Button { store.togglePin(poem.id) } label: { Label(poem.top ? "Remove bookmark" : "Bookmark", systemImage: poem.top ? "bookmark.slash" : "bookmark") }
            Button { router.openEditor(poem: poem.id) } label: { Label(poem.done ? "Edit poem" : "Continue writing", systemImage: "pencil") }
            if store.versions(poem.work).count > 1 { Button { router.push(.versions(poem.id)) } label: { Label("Versions", systemImage: "clock.arrow.circlepath") } }
            if !poem.done { Button { router.finishPoemID = poem.id } label: { Label("Mark as Finished", systemImage: "checkmark.seal") } }
            Button(role: .destructive) { store.deletePoem(poem.id) } label: { Label("Delete", systemImage: "trash") }
        }
    }

    private var mark: some View {
        Group {
            if poem.done {
                Image(systemName: "checkmark").font(.system(size: 12, weight: .heavy)).foregroundStyle(.white)
                    .frame(width: 26, height: 26).background(Circle().fill(Palette.finished))
            } else {
                Image(systemName: "pencil").font(.system(size: 11, weight: .bold)).foregroundStyle(Palette.finished)
                    .frame(width: 26, height: 26).background(Circle().fill(.white.opacity(0.92)))
            }
        }
        .shadow(color: .black.opacity(0.2), radius: 3, y: 1)
    }
    private var dogEar: some View {
        Button { store.togglePin(poem.id) } label: {
            ZStack(alignment: .topTrailing) {
                DogEarShape().fill(poem.top ? theme.tint : Color(hex: "#EFE6DA"))
                    .frame(width: 18, height: 18)
                    .shadow(color: .black.opacity(0.1), radius: 1, x: -1, y: 1)
            }
            .frame(width: 34, height: 34, alignment: .topTrailing)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(poem.top ? "Remove bookmark" : "Bookmark")
    }

    private func open() {
        Haptic.tap()
        if poem.instant || !poem.done { router.openEditor(poem: poem.id); return }
        if store.versions(poem.work).count > 1 { router.push(.versions(poem.id)); return }
        router.peekPoemID = poem.id
    }
}

struct DogEarShape: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: r.minX, y: r.minY))
        p.addLine(to: CGPoint(x: r.maxX, y: r.maxY))
        p.addLine(to: CGPoint(x: r.minX + 4, y: r.maxY))
        p.addQuadCurve(to: CGPoint(x: r.minX, y: r.maxY - 4), control: CGPoint(x: r.minX, y: r.maxY))
        p.closeSubpath()
        return p
    }
}
