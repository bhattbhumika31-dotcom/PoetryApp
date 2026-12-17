import SwiftUI
struct SavePoemSheet: View {
    let title: String
    let text: String
    let poemID: String?
    let onSavedInto: (String, Int) -> Void
    let onClose: (String) -> Void

    @EnvironmentObject var store: Store
    @Environment(\.theme) var theme
    @Environment(\.dismiss) var dismiss
    @State private var saveTitle = ""
    @State private var finished = false
    @State private var pickCol: String?
    @State private var pickTab = "Unfinished"
    @State private var newCol = false
    @State private var newName = ""
    @State private var note: String?

    private var current: Poem? { poemID.flatMap { store.poem($0) }.flatMap { $0.instant ? nil : $0 } }
    private let cols = [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)]

    var body: some View {
        VStack(spacing: 0) {
            SheetGrab()
            ZStack {
                Text(pickCol ?? "Save").font(.sf(17, .semibold)).foregroundStyle(Color(hex: "#1C1C1E")).lineLimit(1).padding(.horizontal, 90)
                HStack {
                    if pickCol != nil {
                        Button { withAnimation(.snappy) { pickCol = nil } } label: {
                            HStack(spacing: 4) { Image(systemName: "chevron.left").font(.system(size: 15, weight: .semibold)); Text("Back").font(.sf(16)) }
                                .foregroundStyle(theme.tint)
                        }
                    } else {
                        Button { dismiss() } label: {
                            Image(systemName: "xmark").font(.system(size: 13, weight: .bold)).foregroundStyle(Color(hex: "#3C3C43"))
                                .frame(width: 34, height: 34).background(Circle().fill(theme.fill))
                        }.accessibilityLabel("Close")
                    }
                    Spacer()
                }
            }
            .padding(.horizontal, 16).padding(.top, 10).padding(.bottom, 12)
            Rectangle().fill(Color(hex: "#3C3C43").opacity(0.12)).frame(height: 0.5)

            ScrollView(showsIndicators: false) {
                if let c = pickCol { pickView(c) } else { mainView }
            }
        }
        .background(Color.white)
        .onAppear {
            let first = text.trimmingCharacters(in: .whitespacesAndNewlines).components(separatedBy: "\n").first ?? ""
            saveTitle = !title.trimmingCharacters(in: .whitespaces).isEmpty ? title : (first.count > 26 ? String(first.prefix(26)) + "…" : first)
            finished = current?.done ?? false
        }
        .alert("New Collection", isPresented: $newCol) {
            TextField("Name", text: $newName)
            Button("Cancel", role: .cancel) { newName = "" }
            Button("Create") { _ = store.newCollection(newName); newName = "" }
        } message: { Text("Give your collection a name.") }
    }

    private var mainView: some View {
        VStack(alignment: .leading, spacing: 0) {
            TextField("Title", text: $saveTitle)
                .font(.sf(17, .medium)).foregroundStyle(Color(hex: "#1C1C1E"))
                .padding(.horizontal, 16).frame(height: 52)
                .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(theme.fill))

            Toggle(isOn: $finished) { Text("Finished poem").font(.sf(17)).foregroundStyle(Color(hex: "#1C1C1E")) }
                .tint(Color(hex: "#34C759"))
                .padding(.horizontal, 16).frame(height: 50)
                .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(theme.fill))
                .padding(.top, 24)

            if let p = current {
                (Text(finished ? "Marks " : "Saves the next draft of ") + Text(p.displayTitle).bold() + Text(finished ? " as finished" : ""))
                    .font(.sf(14)).foregroundStyle(theme.label2).padding(.top, 14).padding(.horizontal, 4)
                Button(finished ? "Mark “\(p.displayTitle)” as Finished" : "Save as Draft \(nextV(p)) of “\(p.displayTitle)”") { saveCurrent(p) }
                    .buttonStyle(PrimaryButton(full: true)).lineLimit(1).padding(.top, 10)
            }

            Text(current == nil ? "SAVE IT IN" : "OR SAVE IT IN").font(.sf(13, .medium)).tracking(0.5).foregroundStyle(Color(hex: "#8E8E93"))
                .padding(.top, 18).padding(.leading, 6).padding(.bottom, 12)

            LazyVGrid(columns: cols, alignment: .center, spacing: 14) {
                tileButton(label: "New", labelColor: theme.tint) {
                    Image(systemName: "plus").font(.system(size: 24, weight: .medium)).foregroundStyle(theme.tint)
                        .frame(width: 62, height: 62)
                        .background(RoundedRectangle(cornerRadius: 17, style: .continuous).fill(Color(hex: "#FBF7F2")))
                        .overlay(RoundedRectangle(cornerRadius: 17, style: .continuous).strokeBorder(Color(hex: "#C9B5A4"), style: StrokeStyle(lineWidth: 1.4, dash: [4, 3])))
                } action: { newCol = true }

                tileButton(label: "Untitled") {
                    Image(systemName: "tray.and.arrow.down").font(.system(size: 22, weight: .medium)).foregroundStyle(.white)
                        .frame(width: 62, height: 62)
                        .background(RoundedRectangle(cornerRadius: 17, style: .continuous).fill(LinearGradient(colors: [Color(hex: "#C2AE9C"), Color(hex: "#8C7462")], startPoint: .top, endPoint: .bottom)))
                        .shadow(color: Color(hex: "#8C7462").opacity(0.35), radius: 8, y: 6)
                } action: {
                    if !store.collections.contains("Untitled") { store.collections.append("Untitled") }
                    saveNew(in: "Untitled")
                }

                ForEach(store.userCollections.filter { $0 != "Untitled" }, id: \.self) { c in
                    tileButton(label: c) { HomeCollectionTile(collection: c) } action: {
                        if finished { saveNew(in: c) } else { pickTab = "Unfinished"; withAnimation(.snappy) { pickCol = c } }
                    }
                }
            }
            if let note { Text(note).font(.sf(13)).foregroundStyle(Color(hex: "#A23B2A")).padding(.top, 12) }
        }
        .padding(.horizontal, 16).padding(.top, 14).padding(.bottom, 30)
    }

    private func tileButton<V: View>(label: String, labelColor: Color = Color(hex: "#2B211B"), @ViewBuilder tile: () -> V, action: @escaping () -> Void) -> some View {
        Button { Haptic.tap(); action() } label: {
            VStack(spacing: 7) {
                tile()
                Text(label).font(.sf(13, .medium)).foregroundStyle(labelColor).lineLimit(1).minimumScaleFactor(0.8)
            }
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(.press)
    }

    private func pickView(_ c: String) -> some View {
        let l = store.poemsIn(c)
        let fin = l.filter(\.done), dr = l.filter { !$0.done }
        let show = pickTab == "Finished" ? fin : dr
        return VStack(alignment: .leading, spacing: 12) {
            let segs = ["Finished · \(fin.count)", "Unfinished · \(dr.count)"]
            Segmented(items: segs, selection: Binding(get: { pickTab == "Finished" ? segs[0] : segs[1] },
                                                      set: { pickTab = $0.hasPrefix("Finished") ? "Finished" : "Unfinished" }))

            Button { saveNew(in: c) } label: {
                HStack(spacing: 12) {
                    Image(systemName: "plus").font(.system(size: 15, weight: .bold)).foregroundStyle(.white)
                        .frame(width: 30, height: 30).background(RoundedRectangle(cornerRadius: 8).fill(store.popOf(c).c))
                    VStack(alignment: .leading, spacing: 1) {
                        Text("New poem in \(c)").font(.sf(16, .semibold)).foregroundStyle(Color(hex: "#1C1C1E"))
                        Text("Starts as Draft 1").font(.serifItalic(13.5)).foregroundStyle(Color(hex: "#8E8E93"))
                    }
                    Spacer()
                    Image(systemName: "chevron.right").font(.system(size: 13, weight: .semibold)).foregroundStyle(Color(hex: "#C7C7CC"))
                }
                .padding(.horizontal, 12).frame(minHeight: 56)
                .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(theme.fill))
            }.buttonStyle(.plain)

            if show.isEmpty {
                Text("No \(pickTab == "Finished" ? "finished" : "unfinished") poems in \(c) yet.").font(.sf(14).italic()).foregroundStyle(theme.label2).padding(.top, 6)
            } else {
                VStack(spacing: 0) {
                    ForEach(Array(show.enumerated()), id: \.element.id) { k, p in
                        if k > 0 { Rectangle().fill(Color(hex: "#3C3C43").opacity(0.2)).frame(height: 0.5).padding(.leading, 14) }
                        Button { saveInto(p) } label: {
                            HStack(spacing: 12) {
                                VStack(alignment: .leading, spacing: 1) {
                                    Text(p.displayTitle).font(.sf(16, .semibold)).foregroundStyle(Color(hex: "#1C1C1E")).lineLimit(1)
                                    Text(p.lines.components(separatedBy: "\n").first { !$0.trimmingCharacters(in: .whitespaces).isEmpty } ?? "")
                                        .font(.serifItalic(13.5)).foregroundStyle(Color(hex: "#8E8E93")).lineLimit(1)
                                }
                                Spacer(minLength: 6)
                                Text("Draft \(nextV(p))").font(.sf(12.5)).foregroundStyle(Color(hex: "#3C3C43"))
                                    .padding(.horizontal, 8).padding(.vertical, 3).background(Capsule().fill(.white))
                                Image(systemName: "chevron.right").font(.system(size: 13, weight: .semibold)).foregroundStyle(Color(hex: "#C7C7CC"))
                            }
                            .padding(.horizontal, 12).frame(minHeight: 56).contentShape(Rectangle())
                        }.buttonStyle(.plain)
                    }
                }
                .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(theme.fill))
            }
            if let note { Text(note).font(.sf(13)).foregroundStyle(Color(hex: "#A23B2A")) }
        }
        .padding(.horizontal, 16).padding(.top, 14).padding(.bottom, 30)
    }
    private var cleanTitle: String {
        let t = saveTitle.trimmingCharacters(in: .whitespaces)
        if !t.isEmpty { return t }
        let first = text.components(separatedBy: "\n").first { !$0.trimmingCharacters(in: .whitespaces).isEmpty } ?? "Untitled"
        return String(first.trimmingCharacters(in: .whitespaces).prefix(30))
    }

    private func nextV(_ p: Poem) -> Int {
        let l = store.versions(p.work)
        return l.isEmpty ? 2 : (l.map(\.v).max() ?? 0) + 1
    }
    private func saveNew(in c: String) {
        guard let r = store.commit(poemID: nil, title: cleanTitle, text: text) else { note = "Write something first"; return }
        store.addToCollection(r.poemID, c)
        if let i = store.index(of: r.poemID) { store.poems[i].tag = c }
        if finished { store.setDone(r.poemID, true) }
        Haptic.success()
        dismiss()
        onClose(finished ? "Finished · saved to \(c)" : "Draft saved to \(c)")
    }
    private func saveInto(_ p: Poem) {
        let wasDone = p.done, oldFinal = p.finalId, oldLines = p.lines
        guard let r = store.commit(poemID: p.id, title: saveTitle.trimmingCharacters(in: .whitespaces).isEmpty ? p.title : cleanTitle, text: text) else {
            note = "No changes since its last draft"; return
        }
        if wasDone, let i = store.index(of: p.id) { store.poems[i].finalId = oldFinal ?? store.poems[i].finalId; store.poems[i].lines = oldLines }
        Haptic.success()
        dismiss()
        onSavedInto(r.poemID, r.version)
    }

    private func saveCurrent(_ p: Poem) {
        let r = store.commit(poemID: p.id, title: cleanTitle, text: text)
        if let i = store.index(of: p.id) { store.poems[i].title = cleanTitle }
        if finished { store.setDone(p.id, true) }
        else if p.done, let i = store.index(of: p.id) { store.poems[i].finalId = p.finalId ?? store.poems[i].finalId; store.poems[i].lines = p.lines }
        Haptic.success()
        dismiss()
        onClose(finished ? "Saved as finished" : (r != nil ? "Saved as Draft \(r!.version)" : "Draft saved"))
    }
}
