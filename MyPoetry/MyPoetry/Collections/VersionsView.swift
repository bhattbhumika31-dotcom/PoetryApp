import SwiftUI
struct VersionsView: View {
    let poemID: String
    @EnvironmentObject var store: Store
    @EnvironmentObject var router: Router
    @EnvironmentObject var toaster: Toaster
    @Environment(\.theme) var theme
    @State private var selecting = false
    @State private var selected: Set<Int> = []
    @State private var open: Draft?

    var body: some View {
        if let p = store.poem(poemID) {
            let all = store.versions(p.work)
            let top = (p.done ? store.finalOf(p) : all.last) ?? all.last
            let rest = all.filter { $0.id != top?.id }.sorted { $0.v > $1.v }
            VStack(spacing: 0) {
                ScreenHeader(p.displayTitle) {
                    Button(selecting ? "Done" : "Select") { withAnimation { selecting.toggle(); selected = [] } }
                        .font(.sf(17, .medium)).foregroundStyle(theme.tint)
                }
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 10) {
                        if let top {
                            label(p.done ? "FINAL" : "LATEST", TimeText.short(top.ts))
                            Button { open = top } label: { finalCard(top, poem: p) }.buttonStyle(PressStyle(scale: 0.98))
                        }
                        if !rest.isEmpty {
                            HStack(alignment: .firstTextBaseline) {
                                Text("DRAFTS").font(.sf(13, .semibold)).tracking(0.8).foregroundStyle(theme.label2)
                                Text("\(rest.count)").font(.sf(12, .bold)).foregroundStyle(theme.label2)
                                    .padding(.horizontal, 7).frame(height: 20).background(Capsule().fill(theme.fill))
                                Spacer()
                                if let a = rest.last, let b = rest.first {
                                    Text(TimeText.dayMonth(a.ts) + " – " + TimeText.dayMonth(b.ts)).font(.sf(13)).foregroundStyle(theme.label2)
                                }
                            }.padding(.top, 14)
                            LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                                ForEach(rest) { d in
                                    Button {
                                        if selecting { if selected.contains(d.id) { selected.remove(d.id) } else { selected.insert(d.id) } }
                                        else { open = d }
                                    } label: { draftCard(d) }.buttonStyle(PressStyle(scale: 0.97))
                                }
                            }
                        }
                    }
                    .padding(.horizontal, 16).padding(.bottom, 130)
                }
                if selecting {
                    HStack {
                        Spacer()
                        Text(selected.isEmpty ? "Select drafts" : "\(selected.count) selected").font(.sf(15, .medium))
                        Spacer()
                        Button {
                            store.deleteDrafts(selected); toaster.show(selected.count == 1 ? "Draft deleted" : "\(selected.count) drafts deleted")
                            selected = []; selecting = false
                        } label: { Image(systemName: "trash").font(.system(size: 20)) }
                        .disabled(selected.isEmpty).foregroundStyle(selected.isEmpty ? theme.label2 : .red)
                    }
                    .padding(.horizontal, 24).frame(height: 56).background(.ultraThinMaterial)
                    .padding(.bottom, 80)
                }
            }
            .background(theme.bg)
            .sheet(item: $open) { d in
                VersionSheet(draft: d, poemID: poemID)
                    .presentationDetents([.fraction(0.75), .large])
                    .presentationCornerRadius(28)
            }
        } else {
            Color.clear
        }
    }

    private func label(_ a: String, _ b: String) -> some View {
        HStack { Text(a).font(.sf(13, .semibold)).tracking(0.8).foregroundStyle(theme.label2); Spacer(); Text(b).font(.sf(13)).foregroundStyle(theme.label2) }
            .padding(.top, 6)
    }

    private func finalCard(_ d: Draft, poem: Poem) -> some View {
        ZStack(alignment: .topLeading) {
            SceneImage(name: store.sceneKey(poem))
            LinearGradient(colors: [.black.opacity(0.25), .black.opacity(0.45)], startPoint: .top, endPoint: .bottom)
            VStack(alignment: .leading, spacing: 10) {
                Text(poem.done ? "Final version" : "Latest version").font(.sf(13, .semibold)).foregroundStyle(.white)
                Text(excerpt(d.text, 6)).font(.serifItalic(15)).lineSpacing(4).foregroundStyle(.white.opacity(0.95))
                    .multilineTextAlignment(.leading)
            }.padding(16)
            VStack { Spacer(); HStack { Spacer()
                Button { router.openEditor(poem: poem.id) } label: {
                    Image(systemName: "pencil").font(.system(size: 13, weight: .semibold)).foregroundStyle(.white)
                        .frame(width: 30, height: 30).background(Circle().fill(.white.opacity(0.25)))
                        .overlay(Circle().strokeBorder(.white.opacity(0.5), lineWidth: 0.5))
                }
            } }.padding(12)
        }
        .frame(height: 178)
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .shadow(color: .black.opacity(0.2), radius: 12, y: 8)
    }

    private func draftCard(_ d: Draft) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(store.versionLabel(d) == "Original" ? "Draft 1" : "Draft \(d.v)").font(.sf(13, .semibold)).foregroundStyle(theme.label)
                Spacer()
                Text(TimeText.dayMonth(d.ts)).font(.sf(12)).foregroundStyle(theme.label2)
            }
            Text(excerpt(d.text, 5)).font(.serifItalic(12.5)).lineSpacing(3).foregroundStyle(Palette.brown.opacity(0.85))
                .frame(maxWidth: .infinity, alignment: .leading).multilineTextAlignment(.leading)
            Spacer(minLength: 0)
            HStack { Spacer()
                Image(systemName: selecting ? (selected.contains(d.id) ? "checkmark.circle.fill" : "circle") : "pencil")
                    .font(.system(size: selecting ? 20 : 12, weight: .semibold))
                    .foregroundStyle(selecting && selected.contains(d.id) ? theme.tint : theme.label2)
                    .frame(width: 26, height: 26).background(Circle().fill(selecting ? .clear : theme.fill))
            }
        }
        .padding(12)
        .frame(height: 132)
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(theme.card))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(selected.contains(d.id) ? theme.tint : theme.sep, lineWidth: selected.contains(d.id) ? 2 : 1))
        .shadow(color: .black.opacity(0.04), radius: 6, y: 3)
    }

    private func excerpt(_ t: String, _ n: Int) -> String {
        let l = t.components(separatedBy: "\n")
        return l.prefix(n).joined(separator: "\n") + (l.count > n ? "…" : "")
    }
}

struct VersionSheet: View {
    let draft: Draft
    let poemID: String
    @EnvironmentObject var store: Store
    @EnvironmentObject var router: Router
    @EnvironmentObject var toaster: Toaster
    @Environment(\.theme) var theme
    @Environment(\.dismiss) var dismiss
    var body: some View {
        let p = store.poem(poemID)
        VStack(spacing: 0) {
            SheetGrab()
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(store.versionLabel(draft)).font(.sf(17, .semibold))
                    Text("Last edited · " + TimeText.short(draft.ts)).font(.sf(13)).foregroundStyle(theme.label2)
                }
                Spacer()
                CircleButton(system: "xmark", size: 30, iconSize: 12) { dismiss() }
            }.padding(.horizontal, 20).padding(.top, 14)
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    Text(draft.title.isEmpty ? (p?.displayTitle ?? "Untitled") : draft.title).font(.serif(24, .bold))
                    Text(draft.text).font(.serif(17)).lineSpacing(7).foregroundStyle(Palette.brown)
                }.frame(maxWidth: .infinity, alignment: .leading).padding(20)
            }
            VStack(spacing: 10) {
                Button("Continue from this version") {
                    dismiss()
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) { router.openEditor(poem: poemID, version: draft.id) }
                }.buttonStyle(PrimaryButton(full: true))
                if let p, p.done, store.finalOf(p)?.id != draft.id {
                    Button("Make this the final version") {
                        let was = store.versionLabel(draft)
                        store.makeFinal(draft.id, of: poemID); dismiss(); toaster.show("\(was) is now the final version")
                    }.buttonStyle(TintedButton(full: true))
                }
            }.padding(.horizontal, 20).padding(.bottom, 20)
        }
        .background(theme.card)
    }
}
