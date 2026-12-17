import SwiftUI
import UIKit

struct CardShareSheet: View {
    let title: String
    let text: String
    let image: UIImage?
    let onAddToCollection: () -> Void
    let onPost: () -> Void
    @EnvironmentObject var toaster: Toaster
    @Environment(\.dismiss) var dismiss
    @State private var more = false

    private let ink = Color(hex: "#2B211B")
    private let people = [("M", "Maya"), ("WC", "Writers’\nCircle"), ("R", "Riya"), ("D", "Dad")]
    private let apps: [(String, [String], String, Bool)] = [
        ("Messages", ["#6EE07A", "#2DBE4B"], "message", false),
        ("Mail", ["#5DB6FF", "#1E7BEA"], "envelope", false),
        ("WhatsApp", ["#62DB86", "#21A956"], "phone.bubble", false),
        ("Instagram", ["#F6B04B", "#E6476B", "#8A4FD1"], "camera", true),
        ("Notes", ["#FFE58A", "#F6C945"], "note.text", false),
        ("More", ["#EFE9E2", "#EFE9E2"], "ellipsis", false),
    ]

    private var lines: Int { text.split(separator: "\n").filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }.count }
    private var words: Int { text.split(whereSeparator: { $0 == " " || $0 == "\n" }).count }
    private var shareText: String { (title.isEmpty ? "" : title + "\n\n") + text }

    var body: some View {
        VStack(spacing: 0) {
            HStack(alignment: .top, spacing: 14) {
                Group {
                    if let image { Image(uiImage: image).resizable().scaledToFill() } else { Color(hex: "#3B2A20") }
                }
                .frame(width: 50, height: 62)
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                .shadow(color: .black.opacity(0.2), radius: 4, y: 2)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title.isEmpty ? "Untitled poem" : title).font(.sf(17, .semibold)).foregroundStyle(ink).lineLimit(1)
                    Text("Poem · \(lines) \(lines == 1 ? "line" : "lines") · \(words) \(words == 1 ? "word" : "words")")
                        .font(.sf(13)).foregroundStyle(Color(hex: "#8A7262"))
                    Button { toaster.show("Sharing as poem card") } label: {
                        Text("Options · Poem card ›").font(.sf(13, .semibold)).foregroundStyle(Color(hex: "#76513E"))
                    }.padding(.top, 1)
                }
                Spacer()
                Button { dismiss() } label: {
                    Image(systemName: "xmark").font(.system(size: 12, weight: .heavy)).foregroundStyle(ink)
                        .frame(width: 30, height: 30).background(Circle().fill(Color(hex: "#EFE9E2")))
                }.accessibilityLabel("Close")
            }
            .padding(.horizontal, 18).padding(.top, 20).padding(.bottom, 14)
            sep

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(alignment: .top, spacing: 16) {
                    ForEach(people.indices, id: \.self) { i in
                        let p = people[i]
                        Button { toaster.show("Sent to \(p.1.replacingOccurrences(of: "\n", with: " "))"); dismiss() } label: {
                            VStack(spacing: 7) {
                                Text(p.0).font(.sf(17, .semibold)).foregroundStyle(.white)
                                    .frame(width: 60, height: 60)
                                    .background(Circle().fill(LinearGradient(colors: [Color(hex: "#C8B5A2"), Color(hex: "#A08A76")], startPoint: .top, endPoint: .bottom)))
                                Text(p.1).font(.sf(12)).foregroundStyle(ink).multilineTextAlignment(.center)
                            }
                            .frame(width: 66)
                        }.buttonStyle(.press)
                    }
                }
                .padding(.horizontal, 18).padding(.vertical, 14)
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 16) {
                    ForEach(apps.indices, id: \.self) { i in
                        let a = apps[i]
                        Button { openApp(a.0) } label: {
                            VStack(spacing: 7) {
                                Image(systemName: a.2).font(.system(size: 24, weight: .medium))
                                    .foregroundStyle(a.0 == "More" ? Color(hex: "#5A4537") : .white)
                                    .frame(width: 60, height: 60)
                                    .background(RoundedRectangle(cornerRadius: 15, style: .continuous)
                                        .fill(LinearGradient(colors: a.1.map { Color(hex: $0) }, startPoint: a.3 ? .bottomLeading : .top, endPoint: a.3 ? .topTrailing : .bottom)))
                                Text(a.0).font(.sf(12)).foregroundStyle(ink)
                            }
                        }.buttonStyle(.press)
                    }
                }
                .padding(.horizontal, 18).padding(.bottom, 14)
            }
            sep

            HStack(alignment: .top, spacing: 0) {
                action("square.on.square", "Copy") {
                    if let image { UIPasteboard.general.image = image } else { UIPasteboard.general.string = shareText }
                    toaster.show("Copied"); dismiss()
                }
                action("arrow.down.to.line", "Save Image") { later { if let image { ShareHelpers.activity([image]) } } }
                action("printer", "Print") { later { printCard() } }
                action(more ? "chevron.up" : "chevron.down", "View More") { withAnimation(.snappy) { more.toggle() } }
            }
            .padding(.horizontal, 10).padding(.top, 16)

            if more {
                VStack(spacing: 0) {
                    row("Save to Files", "folder") { later { saveToFiles() } }
                    line
                    row("Copy as Text", "text.alignleft") { UIPasteboard.general.string = shareText; toaster.show("Text copied"); dismiss() }
                    line
                    row("Add to Collection", "folder.badge.plus") { later { onAddToCollection() } }
                    line
                    row("Post in app", "paperplane") { later { onPost() } }
                }
                .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(.white))
                .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(Color(hex: "#342820").opacity(0.1)))
                .padding(.horizontal, 16).padding(.top, 16)
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
            Spacer(minLength: 0)
        }
        .background(Color.white)
        .presentationDetents([.height(more ? 700 : 490)])
        .presentationCornerRadius(32)
        .presentationDragIndicator(.hidden)
    }

    private var sep: some View { Rectangle().fill(Color(hex: "#3C3C43").opacity(0.12)).frame(height: 0.5).padding(.horizontal, 16) }
    private var line: some View { Rectangle().fill(Color(hex: "#3C3C43").opacity(0.12)).frame(height: 0.5) }
    private func later(_ f: @escaping () -> Void) { dismiss(); DispatchQueue.main.asyncAfter(deadline: .now() + 0.35, execute: f) }

    private func action(_ s: String, _ l: String, _ a: @escaping () -> Void) -> some View {
        Button(action: a) {
            VStack(spacing: 8) {
                Image(systemName: s).font(.system(size: 20, weight: .medium)).foregroundStyle(ink)
                    .frame(width: 58, height: 58)
                    .background(Circle().fill(.white))
                    .overlay(Circle().strokeBorder(Color(hex: "#342820").opacity(0.08)))
                    .shadow(color: .black.opacity(0.08), radius: 6, y: 3)
                Text(l).font(.sf(12.5)).foregroundStyle(ink)
            }
            .frame(maxWidth: .infinity)
        }.buttonStyle(.press)
    }
    private func row(_ t: String, _ s: String, _ a: @escaping () -> Void) -> some View {
        Button(action: a) {
            HStack {
                Text(t).font(.sf(17)).foregroundStyle(ink)
                Spacer()
                Image(systemName: s).font(.system(size: 17)).foregroundStyle(Color(hex: "#76513E"))
            }
            .padding(.horizontal, 18).frame(height: 54).contentShape(Rectangle())
        }.buttonStyle(.plain)
    }

    private func openApp(_ name: String) {
        let items: [Any] = image.map { [$0, shareText] } ?? [shareText]
        let enc = shareText.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
        var url: URL?
        switch name {
        case "Messages": url = URL(string: "sms:&body=\(enc)")
        case "Mail": url = URL(string: "mailto:?body=\(enc)")
        case "WhatsApp": url = URL(string: "whatsapp://send?text=\(enc)")
        default: break
        }
        later {
            if let url { UIApplication.shared.open(url) { ok in if !ok { ShareHelpers.activity(items) } } }
            else { ShareHelpers.activity(items) }
        }
    }
    private func saveToFiles() {
        let name = (title.isEmpty ? "Poem" : title).replacingOccurrences(of: "/", with: "-")
        var urls: [URL] = []
        if let image, let d = image.pngData() {
            let u = FileManager.default.temporaryDirectory.appendingPathComponent(name + ".png"); try? d.write(to: u); urls.append(u)
        } else {
            let u = FileManager.default.temporaryDirectory.appendingPathComponent(name + ".txt"); try? shareText.write(to: u, atomically: true, encoding: .utf8); urls.append(u)
        }
        ShareHelpers.top()?.present(UIDocumentPickerViewController(forExporting: urls, asCopy: true), animated: true)
    }
    private func printCard() {
        let p = UIPrintInteractionController.shared
        let info = UIPrintInfo(dictionary: nil); info.outputType = .photo; info.jobName = title.isEmpty ? "Poem" : title
        p.printInfo = info
        if let image { p.printingItem = image } else { p.printFormatter = UISimpleTextPrintFormatter(text: shareText) }
        p.present(animated: true)
    }
}

enum ShareHelpers {
    @MainActor static func top() -> UIViewController? {
        let scene = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first
        var t = scene?.windows.first(where: \.isKeyWindow)?.rootViewController
        while let n = t?.presentedViewController { t = n }
        return t
    }
    @MainActor static func activity(_ items: [Any]) {
        top()?.present(UIActivityViewController(activityItems: items, applicationActivities: nil), animated: true)
    }
}

struct CardSaveSheet: View {
    let title: String
    let text: String
    @EnvironmentObject var store: Store
    @EnvironmentObject var toaster: Toaster
    @Environment(\.theme) var theme
    @Environment(\.dismiss) var dismiss
    @State private var cardTitle = ""
    @State private var newCol = false
    @State private var newName = ""
    private let ink = Color(hex: "#2B211B")

    var body: some View {
        VStack(spacing: 0) {
            SheetGrab()
            ZStack {
                Text("Save card").font(.sf(19, .semibold)).foregroundStyle(ink)
                HStack {
                    Button { dismiss() } label: {
                        Image(systemName: "xmark").font(.system(size: 14, weight: .bold)).foregroundStyle(Color(hex: "#3C3C43"))
                            .frame(width: 40, height: 40).background(Circle().fill(theme.fill))
                    }.accessibilityLabel("Close")
                    Spacer()
                }
            }
            .padding(.horizontal, 16).padding(.top, 10).padding(.bottom, 12)
            Rectangle().fill(Color(hex: "#3C3C43").opacity(0.12)).frame(height: 0.5)

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 0) {
                    TextField("Title", text: Binding(get: { cardTitle }, set: { cardTitle = String($0.prefix(60)) }))
                        .font(.sf(18, .medium)).foregroundStyle(ink)
                        .padding(.horizontal, 18).frame(height: 56)
                        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(theme.fill))

                    Text("SAVE IT IN").font(.sf(13, .medium)).tracking(0.5).foregroundStyle(Color(hex: "#8E8E93"))
                        .padding(.top, 24).padding(.leading, 8).padding(.bottom, 14)

                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 4), spacing: 16) {
                        tile("New", labelColor: theme.tint) {
                            Image(systemName: "plus").font(.system(size: 24, weight: .medium)).foregroundStyle(theme.tint)
                                .frame(width: 62, height: 62)
                                .background(RoundedRectangle(cornerRadius: 17, style: .continuous).fill(Color(hex: "#FBF7F2")))
                                .overlay(RoundedRectangle(cornerRadius: 17, style: .continuous).strokeBorder(Color(hex: "#C9B5A4"), style: StrokeStyle(lineWidth: 1.4, dash: [4, 3])))
                        } action: { newCol = true }
                        tile("Untitled") {
                            Image(systemName: "tray.and.arrow.down").font(.system(size: 22, weight: .medium)).foregroundStyle(.white)
                                .frame(width: 62, height: 62)
                                .background(RoundedRectangle(cornerRadius: 17, style: .continuous).fill(LinearGradient(colors: [Color(hex: "#C2AE9C"), Color(hex: "#8C7462")], startPoint: .top, endPoint: .bottom)))
                                .shadow(color: Color(hex: "#8C7462").opacity(0.35), radius: 8, y: 6)
                        } action: { save(to: "Untitled") }
                        ForEach(store.userCollections.filter { $0 != "Untitled" }, id: \.self) { c in
                            tile(c) { HomeCollectionTile(collection: c) } action: { save(to: c) }
                        }
                    }
                }
                .padding(.horizontal, 16).padding(.top, 16).padding(.bottom, 30)
            }
        }
        .background(Color.white)
        .onAppear { cardTitle = (title.trimmingCharacters(in: .whitespaces).isEmpty ? "Untitled" : title) + " · Card" }
        .alert("New Collection", isPresented: $newCol) {
            TextField("Name", text: $newName)
            Button("Cancel", role: .cancel) { newName = "" }
            Button("Create") { _ = store.newCollection(newName); newName = "" }
        } message: { Text("Give your collection a name.") }
    }

    private func tile<V: View>(_ label: String, labelColor: Color = Color(hex: "#2B211B"), @ViewBuilder _ t: () -> V, action: @escaping () -> Void) -> some View {
        Button { Haptic.tap(); action() } label: {
            VStack(spacing: 7) {
                t()
                Text(label).font(.sf(14, .medium)).foregroundStyle(labelColor).lineLimit(1).minimumScaleFactor(0.8)
            }
            .frame(maxWidth: .infinity)
        }.buttonStyle(.press)
    }

    private func save(to col: String) {
        if !store.collections.contains(col) { store.collections.append(col) }
        let t = cardTitle.trimmingCharacters(in: .whitespaces).isEmpty ? (title.isEmpty ? "Untitled" : title) + " · Card" : cardTitle
        let body = text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "Card" : text
        if let r = store.commit(poemID: nil, title: t, text: body) {
            store.addToCollection(r.poemID, col)
            if let i = store.index(of: r.poemID) { store.poems[i].tag = col }
        }
        Haptic.success(); toaster.show("Card saved to \(col)"); dismiss()
    }
}
