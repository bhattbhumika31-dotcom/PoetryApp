import SwiftUI
struct PeekSheet: View {
    let poemID: String
    @EnvironmentObject var store: Store
    @EnvironmentObject var router: Router
    @Environment(\.theme) var theme
    @Environment(\.dismiss) var dismiss
    var body: some View {
        if let p = store.poem(poemID) {
            VStack(spacing: 0) {
                SheetGrab()
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Finished Poem").font(.sf(17, .semibold)).foregroundStyle(theme.label)
                        Text("Edited " + TimeText.rel(store.lastEdited(p))).font(.sf(13)).foregroundStyle(theme.label2)
                    }
                    Spacer()
                    CircleButton(system: "xmark", size: 30, iconSize: 12) { dismiss() }
                }
                .padding(.horizontal, 20).padding(.top, 14).padding(.bottom, 6)
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 14) {
                        Text(p.displayTitle).font(.serif(26, .bold)).foregroundStyle(Palette.brown)
                        Text(p.lines).font(.serif(18)).lineSpacing(8).foregroundStyle(Palette.brown)
                            .textSelection(.enabled)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, 24).padding(.vertical, 14)
                }
                Button("Edit Poem") {
                    dismiss()
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) { router.openEditor(poem: poemID) }
                }
                .buttonStyle(PrimaryButton(full: true)).padding(.horizontal, 20).padding(.bottom, 16)
            }
            .background(theme.card)
        }
    }
}
struct FinishSheet: View {
    let poemID: String
    @EnvironmentObject var store: Store
    @EnvironmentObject var toaster: Toaster
    @Environment(\.theme) var theme
    @Environment(\.dismiss) var dismiss
    @State private var pick: Int?
    @State private var keep = true

    var body: some View {
        let p = store.poem(poemID)
        let l = Array(store.versions(p?.work).reversed())
        VStack(spacing: 0) {
            SheetGrab()
            ZStack {
                Text("Mark as Finished").font(.sf(17, .semibold))
                HStack { Button("Cancel") { dismiss() }.foregroundStyle(theme.tint); Spacer() }
            }.padding(.horizontal, 20).padding(.vertical, 14)
            ScrollView {
                VStack(alignment: .leading, spacing: 10) {
                    if l.count <= 1 {
                        Text("This poem has one version. It becomes the finished poem.").font(.sf(15)).foregroundStyle(theme.label2)
                    } else {
                        Text("Which version is the finished poem?").font(.sf(15, .semibold)).foregroundStyle(theme.label2)
                        VStack(spacing: 0) {
                            ForEach(l) { d in
                                radioRow(on: (pick ?? l.first?.id) == d.id,
                                         title: d.id == l.first?.id ? "Latest" : (d.v == 1 ? "Original" : "Draft \(d.v)"),
                                         em: TimeText.rel(d.ts),
                                         sub: d.text.components(separatedBy: "\n").prefix(2).joined(separator: " / ")) { pick = d.id }
                                if d.id != l.last?.id { Divider().padding(.leading, 48) }
                            }
                        }
                        .background(RoundedRectangle(cornerRadius: 14).fill(theme.card)).overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(theme.sep))
                        let others = l.count - 1
                        Text("The other \(others) \(others == 1 ? "version" : "versions")").font(.sf(15, .semibold)).foregroundStyle(theme.label2).padding(.top, 10)
                        VStack(spacing: 0) {
                            radioRow(on: keep, title: "Keep them", em: nil, sub: "You can still open them in Versions.") { keep = true }
                            Divider().padding(.leading, 48)
                            radioRow(on: !keep, title: "Delete them", em: nil, sub: "Only the finished poem stays.") { keep = false }
                        }
                        .background(RoundedRectangle(cornerRadius: 14).fill(theme.card)).overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(theme.sep))
                    }
                }.padding(.horizontal, 20)
            }
            Button("Mark as Finished") {
                let chosen = pick ?? l.first?.id
                store.setDone(poemID, true, finalId: chosen)
                if !keep, let chosen { store.deleteDrafts(Set(l.map(\.id).filter { $0 != chosen })) }
                Haptic.success(); toaster.show("Marked as finished"); dismiss()
            }
            .buttonStyle(PrimaryButton(full: true)).padding(20)
        }
        .background(theme.bg)
    }

    private func radioRow(on: Bool, title: String, em: String?, sub: String, _ a: @escaping () -> Void) -> some View {
        Button(action: a) {
            HStack(alignment: .top, spacing: 14) {
                Image(systemName: on ? "checkmark.circle.fill" : "circle").font(.system(size: 22)).foregroundStyle(on ? theme.tint : theme.label2.opacity(0.5))
                VStack(alignment: .leading, spacing: 3) {
                    HStack { Text(title).font(.sf(16, .semibold)).foregroundStyle(theme.label); if let em { Text(em).font(.sf(13).italic()).foregroundStyle(theme.label2) } }
                    Text(sub).font(.sf(13)).foregroundStyle(theme.label2).lineLimit(2).multilineTextAlignment(.leading)
                }
                Spacer()
            }.padding(14).contentShape(Rectangle())
        }.buttonStyle(.plain)
    }
}
