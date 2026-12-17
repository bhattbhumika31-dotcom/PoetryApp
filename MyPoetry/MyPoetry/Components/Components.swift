import SwiftUI
import UIKit

struct SceneImage: View {
    let name: String
    var blur: CGFloat = 0
    var body: some View {
        GeometryReader { g in
            Image(name)
                .resizable()
                .scaledToFill()
                .frame(width: g.size.width, height: g.size.height)
                .blur(radius: blur)
                .scaleEffect(blur > 0 ? 1.18 : 1)
                .clipped()
                .contentShape(Rectangle())
        }
    }
}

struct StoredImage: View {
    let name: String
    var body: some View {
        if let ui = UIImage(named: name) ?? MediaStore.image(name) {
            Image(uiImage: ui).resizable().scaledToFill()
        } else {
            LinearGradient(colors: [Color(hex: "#B68C70"), Color(hex: "#76513E")], startPoint: .topLeading, endPoint: .bottomTrailing)
        }
    }
}

struct Avatar: View {
    let key: String
    var size: CGFloat
    var ring: Bool = false
    @EnvironmentObject var explore: ExploreStore

    var colors: [Color] {
        if key == "me" || key == "A" { return ExploreStore.meBackgrounds[explore.meBg].map { Color(hex: $0) } }
        return (ExploreStore.avc[key] ?? ["#B68C70", "#76513E"]).map { Color(hex: $0) }
    }
    var body: some View {
        ZStack {
            Circle().fill(LinearGradient(colors: colors, startPoint: .topLeading, endPoint: .bottomTrailing))
            Image("avatar_" + (key == "A" ? "me" : key))
                .resizable().scaledToFill()
                .clipShape(Circle())
        }
        .frame(width: size, height: size)
        .padding(ring ? size * 0.06 : 0)
        .background(ring ? Circle().fill(Color.white) : nil)
        .overlay(ring ? Circle().strokeBorder(AngularGradient(colors: [Color(hex: "#F0589A"), Color(hex: "#C2405E"), Color(hex: "#E8541E"), Color(hex: "#F0589A")], center: .center), lineWidth: size * 0.05) : nil)
    }
}

struct CircleButton: View {
    let system: String
    var size: CGFloat = 40
    var iconSize: CGFloat = 17
    var filled = false
    var weight: Font.Weight = .semibold
    let action: () -> Void
    @Environment(\.theme) var theme
    var body: some View {
        Button(action: { Haptic.tap(); action() }) {
            Image(systemName: system)
                .font(.system(size: iconSize, weight: weight))
                .foregroundStyle(filled ? theme.onTint : theme.label)
                .frame(width: size, height: size)
                .background(Circle().fill(filled ? theme.tint : theme.fill))
                .shadow(color: filled ? theme.tint.opacity(0.5) : .clear, radius: 8, y: 6)
        }
        .buttonStyle(.press)
    }
}

struct BackButton: View {
    let action: () -> Void
    var body: some View { CircleButton(system: "chevron.left", size: 40, iconSize: 18, action: action) }
}

struct SearchField: View {
    let placeholder: String
    @Binding var text: String
    @Environment(\.theme) var theme
    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass").font(.system(size: 16, weight: .medium)).foregroundStyle(theme.label2)
            TextField(placeholder, text: $text)
                .font(.sf(17))
                .foregroundStyle(theme.label)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
            if !text.isEmpty {
                Button { text = "" } label: { Image(systemName: "xmark.circle.fill").foregroundStyle(theme.label2.opacity(0.6)) }
            }
        }
        .padding(.horizontal, 14)
        .frame(height: 38)
        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(theme.fill))
    }
}

struct SectionHead: View {
    let title: String
    var action: (() -> Void)? = nil
    var actionTitle = "See All"
    @Environment(\.theme) var theme
    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title).font(.sf(22, .bold)).tracking(-0.4).foregroundStyle(Palette.ink)
            Spacer()
            if let action {
                Button(actionTitle) { Haptic.tap(); action() }
                    .font(.sf(17, .medium)).foregroundStyle(theme.tint)
            }
        }
    }
}

struct TagPill: View {
    let text: String
    var color: Color = Palette.finished
    var bg: Color = Palette.finishedBg
    var body: some View {
        Text(text).font(.sf(12, .medium)).foregroundStyle(color)
            .padding(.horizontal, 9).frame(height: 22)
            .background(Capsule().fill(bg))
    }
}

struct StatusLabel: View {
    let done: Bool
    var versions: Int = 0
    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: done ? "checkmark" : "pencil").font(.system(size: 11, weight: .bold))
            Text(done ? "Finished" : (versions > 1 ? "Draft · v\(versions)" : "Draft"))
                .font(.sf(13, .semibold))
        }
        .foregroundStyle(done ? Palette.finished : Palette.draft)
    }
}

struct SheetGrab: View {
    @Environment(\.theme) var theme
    var body: some View { Capsule().fill(theme.fill2).frame(width: 36, height: 5).padding(.top, 8) }
}

struct SheetNav: View {
    let title: String
    var leading: AnyView? = nil
    var showDone = true
    let done: () -> Void
    @Environment(\.theme) var theme
    var body: some View {
        ZStack {
            Text(title).font(.sf(17, .semibold)).foregroundStyle(theme.label)
            HStack {
                if let leading { leading } else { Color.clear.frame(width: 30, height: 30) }
                Spacer()
                if showDone {
                    Button { Haptic.tap(); done() } label: {
                        Image(systemName: "checkmark").font(.system(size: 13, weight: .heavy))
                            .foregroundStyle(theme.onTint)
                            .frame(width: 30, height: 30)
                            .background(Circle().fill(theme.tint))
                            .shadow(color: theme.tint.opacity(0.5), radius: 6, y: 4)
                    }.buttonStyle(.press)
                }
            }
        }
        .padding(.horizontal, 16).padding(.vertical, 12)
    }
}

struct Segmented: View {
    let items: [String]
    @Binding var selection: String
    var height: CGFloat = 32
    @Environment(\.theme) var theme
    @Namespace private var ns
    var body: some View {
        HStack(spacing: 0) {
            ForEach(items, id: \.self) { it in
                Button {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) { selection = it }
                } label: {
                    Text(it).font(.sf(13, selection == it ? .semibold : .medium))
                        .foregroundStyle(theme.label)
                        .frame(maxWidth: .infinity).frame(height: height - 4)
                        .background {
                            if selection == it {
                                RoundedRectangle(cornerRadius: 8, style: .continuous).fill(theme.card)
                                    .shadow(color: .black.opacity(0.08), radius: 4, y: 3)
                                    .matchedGeometryEffect(id: "thumb", in: ns)
                            }
                        }
                }.buttonStyle(.plain)
            }
        }
        .padding(2)
        .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(theme.fill))
    }
}

struct SwitchRow: View {
    let title: String
    @Binding var on: Bool
    @Environment(\.theme) var theme
    var body: some View {
        Toggle(isOn: $on) { Text(title).font(.sf(16)).foregroundStyle(theme.label) }
            .tint(theme.tint)
            .padding(.horizontal, 14).frame(height: 46)
    }
}

struct FlowLayout: Layout {
    var spacing: CGFloat = 8
    var lineSpacing: CGFloat = 8
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let w = proposal.width ?? .infinity
        var x: CGFloat = 0, y: CGFloat = 0, lineH: CGFloat = 0, maxX: CGFloat = 0
        for s in subviews {
            let sz = s.sizeThatFits(.unspecified)
            if x + sz.width > w, x > 0 { x = 0; y += lineH + lineSpacing; lineH = 0 }
            x += sz.width + spacing; lineH = max(lineH, sz.height); maxX = max(maxX, x - spacing)
        }
        return CGSize(width: proposal.width ?? maxX, height: y + lineH)
    }
    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX, y = bounds.minY, lineH: CGFloat = 0
        for s in subviews {
            let sz = s.sizeThatFits(.unspecified)
            if x + sz.width > bounds.maxX, x > bounds.minX { x = bounds.minX; y += lineH + lineSpacing; lineH = 0 }
            s.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(sz))
            x += sz.width + spacing; lineH = max(lineH, sz.height)
        }
    }
}

@MainActor
final class Toaster: ObservableObject {
    @Published var message: String?
    private var task: Task<Void, Never>?
    func show(_ m: String) {
        task?.cancel()
        withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) { message = m }
        task = Task { @MainActor in
            try? await Task.sleep(nanoseconds: 1_800_000_000)
            guard !Task.isCancelled else { return }
            withAnimation(.easeOut(duration: 0.25)) { message = nil }
        }
    }
}

struct ToastOverlay: View {
    @EnvironmentObject var toaster: Toaster
    var body: some View {
        VStack {
            Spacer()
            if let m = toaster.message {
                Text(m).font(.sf(14, .medium)).foregroundStyle(.white)
                    .padding(.horizontal, 16).padding(.vertical, 10)
                    .background(Capsule().fill(Color(hex: "#2B211B").opacity(0.92)))
                    .shadow(color: .black.opacity(0.2), radius: 12, y: 6)
                    .padding(.bottom, 120)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .allowsHitTesting(false)
    }
}

struct BlurView: UIViewRepresentable {
    var style: UIBlurEffect.Style = .systemUltraThinMaterialLight
    func makeUIView(context: Context) -> UIVisualEffectView { UIVisualEffectView(effect: UIBlurEffect(style: style)) }
    func updateUIView(_ v: UIVisualEffectView, context: Context) { v.effect = UIBlurEffect(style: style) }
}

struct CollectionArt: View {
    let art: String
    var body: some View { Image("art_" + art).resizable().renderingMode(.template).scaledToFit() }
}

enum MediaStore {
    static var dir: URL {
        let d = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("media", isDirectory: true)
        try? FileManager.default.createDirectory(at: d, withIntermediateDirectories: true)
        return d
    }
    static func save(_ image: UIImage) -> String? {
        let name = "img_\(UUID().uuidString).jpg"
        guard let data = image.jpegData(compressionQuality: 0.85) else { return nil }
        try? data.write(to: dir.appendingPathComponent(name))
        return name
    }
    static func image(_ name: String) -> UIImage? { UIImage(contentsOfFile: dir.appendingPathComponent(name).path) }
    static func url(_ name: String) -> URL { dir.appendingPathComponent(name) }
}

extension View {
    func softCard(radius: CGFloat = 22) -> some View {
        self.background(RoundedRectangle(cornerRadius: radius, style: .continuous).fill(Color.white))
            .overlay(RoundedRectangle(cornerRadius: radius, style: .continuous).strokeBorder(Color(hex: "#342820").opacity(0.06)))
            .shadow(color: Color(hex: "#342820").opacity(0.12), radius: 14, y: 8)
    }
    @ViewBuilder func `if`<V: View>(_ c: Bool, _ t: (Self) -> V) -> some View { if c { t(self) } else { self } }
}
