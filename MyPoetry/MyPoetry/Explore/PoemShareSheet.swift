import SwiftUI
import UIKit
struct PoemShareSheet: View {
    let post: Post
    @EnvironmentObject var toaster: Toaster
    @EnvironmentObject var explore: ExploreStore
    @Environment(\.dismiss) var dismiss
    @State private var more = false

    private let ink = Color(hex: "#2B211B")
    private let people = [("NR", "Naina"), ("ZK", "Zoya"), ("KB", "Kabir"), ("MP", "Meera")]
    private struct AppItem { let name: String; let colors: [String]; let icon: String; let angle: Bool }
    private let apps = [
        AppItem(name: "Messages", colors: ["#6EE07A", "#2DBE4B"], icon: "message", angle: false),
        AppItem(name: "Mail", colors: ["#5DB6FF", "#1E7BEA"], icon: "envelope", angle: false),
        AppItem(name: "WhatsApp", colors: ["#62DB86", "#21A956"], icon: "phone.bubble", angle: false),
        AppItem(name: "Instagram", colors: ["#F6B04B", "#E6476B", "#8A4FD1"], icon: "camera", angle: true),
        AppItem(name: "Notes", colors: ["#FFE58A", "#F6C945"], icon: "note.text", angle: false),
        AppItem(name: "More", colors: ["#EFE9E2", "#EFE9E2"], icon: "ellipsis", angle: false),
    ]

    private var link: String { "https://mypoetry.app/p/\(post.id)" }
    private var poemText: String { post.title + "\n\n" + post.lines.joined(separator: "\n") + "\n\n— " + post.n + " · My Poetry" }

    var body: some View {
        VStack(spacing: 0) {
            HStack(alignment: .top, spacing: 14) {
                SceneImage(name: post.sceneImage)
                    .frame(width: 50, height: 62)
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                    .shadow(color: .black.opacity(0.18), radius: 4, y: 2)
                VStack(alignment: .leading, spacing: 2) {
                    Text(post.title).font(.sf(17, .semibold)).foregroundStyle(ink)
                    Text("\(post.n) · Poem").font(.sf(13)).foregroundStyle(Color(hex: "#8A7262"))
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
                HStack(spacing: 16) {
                    ForEach(people.indices, id: \.self) { i in
                        let p = people[i]
                        Button { toaster.show("Sent to \(p.1)"); dismiss() } label: {
                            VStack(spacing: 7) {
                                Text(p.0).font(.sf(17, .semibold)).foregroundStyle(.white)
                                    .frame(width: 60, height: 60)
                                    .background(Circle().fill(LinearGradient(colors: [Color(hex: "#C8B5A2"), Color(hex: "#A08A76")], startPoint: .top, endPoint: .bottom)))
                                Text(p.1).font(.sf(12)).foregroundStyle(ink)
                            }
                        }.buttonStyle(.press)
                    }
                }
                .padding(.horizontal, 18).padding(.vertical, 14)
            }
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 16) {
                    ForEach(apps, id: \.name) { a in
                        Button { openApp(a.name) } label: {
                            VStack(spacing: 7) {
                                Image(systemName: a.icon).font(.system(size: 24, weight: .medium))
                                    .foregroundStyle(a.name == "More" ? Color(hex: "#5A4537") : .white)
                                    .frame(width: 60, height: 60)
                                    .background(RoundedRectangle(cornerRadius: 15, style: .continuous)
                                        .fill(LinearGradient(colors: a.colors.map { Color(hex: $0) },
                                                             startPoint: a.angle ? .bottomLeading : .top, endPoint: a.angle ? .topTrailing : .bottom)))
                                Text(a.name).font(.sf(12)).foregroundStyle(ink)
                            }
                        }.buttonStyle(.press)
                    }
                }
                .padding(.horizontal, 18).padding(.bottom, 14)
            }
            sep
            HStack(alignment: .top, spacing: 0) {
                action("link", "Copy Link") { UIPasteboard.general.string = link; toaster.show("Link copied"); dismiss() }
                action("arrow.down.to.line", "Save Image") { saveImage() }
                action("folder.badge.plus", "Save to\nCollection") {
                    if !explore.isSaved(post.id) { explore.toggleSave(post.id) }
                    toaster.show("Added to collection"); dismiss()
                }
                action(more ? "chevron.up" : "chevron.down", "View More") { withAnimation(.snappy) { more.toggle() } }
            }
            .padding(.horizontal, 10).padding(.top, 16)

            if more {
                VStack(spacing: 0) {
                    listRow("Copy as Text", "text.alignleft") { UIPasteboard.general.string = poemText; toaster.show("Text copied"); dismiss() }
                    Rectangle().fill(Color(hex: "#3C3C43").opacity(0.12)).frame(height: 0.5)
                    listRow("Save to Files", "folder") { saveToFiles() }
                    Rectangle().fill(Color(hex: "#3C3C43").opacity(0.12)).frame(height: 0.5)
                    listRow("Print", "printer") { printPoem() }
                }
                .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(.white))
                .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(Color(hex: "#342820").opacity(0.1)))
                .padding(.horizontal, 16).padding(.top, 16)
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
            Spacer(minLength: 0)
        }
        .background(Color.white)
        .presentationDetents([.height(more ? 640 : 470)])
        .presentationCornerRadius(32)
        .presentationDragIndicator(.hidden)
    }

    private var sep: some View { Rectangle().fill(Color(hex: "#3C3C43").opacity(0.12)).frame(height: 0.5).padding(.horizontal, 16) }

    private func action(_ s: String, _ l: String, _ a: @escaping () -> Void) -> some View {
        Button(action: a) {
            VStack(spacing: 8) {
                Image(systemName: s).font(.system(size: 20, weight: .medium)).foregroundStyle(ink)
                    .frame(width: 58, height: 58)
                    .background(Circle().fill(.white))
                    .overlay(Circle().strokeBorder(Color(hex: "#342820").opacity(0.08)))
                    .shadow(color: .black.opacity(0.08), radius: 6, y: 3)
                Text(l).font(.sf(12.5)).foregroundStyle(ink).multilineTextAlignment(.center).lineLimit(2)
            }
            .frame(maxWidth: .infinity)
        }.buttonStyle(.press)
    }
    private func listRow(_ t: String, _ s: String, _ a: @escaping () -> Void) -> some View {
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
        let enc = poemText.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
        var url: URL?
        switch name {
        case "Messages": url = URL(string: "sms:&body=\(enc)")
        case "Mail": url = URL(string: "mailto:?subject=\(post.title.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? "")&body=\(enc)")
        case "WhatsApp": url = URL(string: "whatsapp://send?text=\(enc)")
        case "Instagram": url = URL(string: "instagram://app")
        default: break
        }
        if let url, UIApplication.shared.canOpenURL(url) || name == "Messages" || name == "Mail" {
            UIApplication.shared.open(url) { ok in if !ok { Self.presentActivity([poemText]) } }
        } else {
            Self.presentActivity([poemText])
        }
    }

    @MainActor private func cardImage() -> UIImage? {
        let v = ZStack {
            SceneImage(name: post.sceneImage)
            LinearGradient(colors: [.black.opacity(0.15), .black.opacity(0.45)], startPoint: .top, endPoint: .bottom)
            VStack(spacing: 14) {
                Text(post.title.uppercased()).font(.sf(13, .medium)).tracking(2.6).foregroundStyle(.white.opacity(0.9))
                Text(post.lines.joined(separator: "\n")).font(.serifItalic(20)).multilineTextAlignment(.center).foregroundStyle(.white).lineSpacing(4)
                Text("— " + post.n).font(.sf(11, .semibold)).tracking(1.4).foregroundStyle(.white.opacity(0.85)).padding(.top, 8)
            }.padding(28)
        }
        .frame(width: 360, height: 450)
        let r = ImageRenderer(content: v); r.scale = 3
        return r.uiImage
    }
    private func saveImage() {
        guard let img = cardImage() else { return }
        dismiss()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { Self.presentActivity([img]) }
    }
    private func saveToFiles() {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(post.title.replacingOccurrences(of: "/", with: "-") + ".txt")
        try? poemText.write(to: url, atomically: true, encoding: .utf8)
        dismiss()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
            let picker = UIDocumentPickerViewController(forExporting: [url], asCopy: true)
            Self.topController()?.present(picker, animated: true)
        }
    }
    private func printPoem() {
        let p = UIPrintInteractionController.shared
        let info = UIPrintInfo(dictionary: nil); info.outputType = .general; info.jobName = post.title
        p.printInfo = info
        p.printFormatter = UISimpleTextPrintFormatter(text: poemText)
        dismiss()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { p.present(animated: true) }
    }

    static func topController() -> UIViewController? {
        let scene = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first
        var top = scene?.windows.first(where: \.isKeyWindow)?.rootViewController
        while let next = top?.presentedViewController { top = next }
        return top
    }
    static func presentActivity(_ items: [Any]) {
        let vc = UIActivityViewController(activityItems: items, applicationActivities: nil)
        topController()?.present(vc, animated: true)
    }
}
