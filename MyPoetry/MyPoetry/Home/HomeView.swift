import SwiftUI

struct HomeView: View {
    @EnvironmentObject var store: Store
    @EnvironmentObject var router: Router
    @Environment(\.theme) var theme
    @State private var query = ""
    @State private var newCol = false
    @State private var newName = ""

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 0) {
                    GreetingHeader(title: "My Poetry")
                        .padding(.top, 8)

                    SearchField(placeholder: "Search poems and words", text: $query)
                        .padding(.top, 14)

                    InstantCard { router.instant = InstantRequest() }
                        .padding(.top, 20)

                    SectionHead(title: "Collections") { router.push(.shelf) }
                        .padding(.top, 26)
                    collectionsRow
                        .padding(.top, 12)

                    SectionHead(title: "Recents") { router.push(.recents) }
                        .padding(.top, 24)
                    recentsList
                        .padding(.top, 12)
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 130)
            }
            .scrollDismissesKeyboard(.immediately)
            .background(theme.bg)
            Button { Haptic.tap(); router.openEditor() } label: {
                Image("icon_compose").renderingMode(.template).resizable().frame(width: 28, height: 28)
                    .foregroundStyle(theme.onTint)
                    .frame(width: 60, height: 60)
                    .background(Circle().fill(theme.tint))
                    .overlay(Circle().strokeBorder(.white.opacity(0.25), lineWidth: 0.5))
                    .shadow(color: theme.tint.opacity(0.6), radius: 12, y: 10)
            }
            .buttonStyle(.press)
            .padding(.trailing, 18)
            .padding(.bottom, 96)
            .accessibilityLabel("New poem")
        }
        .alert("New Collection", isPresented: $newCol) {
            TextField("Name", text: $newName)
            Button("Cancel", role: .cancel) { newName = "" }
            Button("Create") {
                if store.newCollection(newName) { router.push(.book(newName.trimmingCharacters(in: .whitespaces))) }
                newName = ""
            }
        } message: { Text("Give your collection a name.") }
    }

    private var collectionsRow: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(alignment: .top, spacing: 18) {
                ForEach(Array(store.userCollections.prefix(5)), id: \.self) { c in
                    Button { Haptic.tap(); router.push(.book(c)) } label: {
                        VStack(spacing: 7) {
                            HomeCollectionTile(collection: c)
                            Text(c).font(.sf(13, .medium)).foregroundStyle(theme.label).lineLimit(1)
                        }.frame(width: 62)
                    }.buttonStyle(.press)
                }
                Button { newCol = true } label: {
                    VStack(spacing: 7) {
                        Image(systemName: "plus").font(.system(size: 22, weight: .semibold)).foregroundStyle(theme.tint)
                            .frame(width: 62, height: 62)
                            .background(RoundedRectangle(cornerRadius: 17, style: .continuous).fill(theme.fill))
                        Text("New").font(.sf(13, .medium)).foregroundStyle(theme.label)
                    }.frame(width: 62)
                }.buttonStyle(.press)
            }
            .padding(.horizontal, 20).padding(.vertical, 6)
        }
        .padding(.horizontal, -20)
    }

    @ViewBuilder private var recentsList: some View {
        let all = store.recents
        let list = query.isEmpty ? Array(all.prefix(10)) : all.filter { store.matches($0, query) }
        if all.isEmpty {
            Text("Nothing here yet. Tap the pen to start a poem.").emptyStyle()
        } else if list.isEmpty {
            Text("No poems match “\(query)”.").emptyStyle()
        } else {
            LazyVStack(spacing: 12) {
                ForEach(list) { p in RecentCard(poem: p) }
            }
        }
    }
}

extension Text {
    func emptyStyle() -> some View {
        self.font(.serifItalic(15)).foregroundStyle(Color(hex: "#7A6658"))
            .multilineTextAlignment(.center).frame(maxWidth: .infinity).padding(.vertical, 30)
    }
}

struct GreetingHeader: View {
    let title: String
    @EnvironmentObject var store: Store
    @EnvironmentObject var router: Router
    @Environment(\.theme) var theme
    var body: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 0) {
                Text("Good evening, \(store.firstName)")
                    .font(.sf(15).italic()).foregroundStyle(theme.tint.opacity(0.85))
                Text(title).font(.sf(34, .bold)).tracking(-0.6).foregroundStyle(Palette.ink)
            }
            Spacer()
            Button { Haptic.tap(); router.push(.profile("me")) } label: { Avatar(key: "me", size: 44, ring: true) }
                .buttonStyle(.press)
                .accessibilityLabel("Your profile")
        }
    }
}

struct HomeCollectionTile: View {
    let collection: String
    var size: CGFloat = 62
    @EnvironmentObject var store: Store
    var body: some View {
        let pop = store.popOf(collection)
        ZStack {
            SceneImage(name: store.sceneFor(collection))
            LinearGradient(colors: [.black.opacity(0.05), .black.opacity(0.25)], startPoint: .top, endPoint: .bottom)
            Image(store.tileIcon(collection)).renderingMode(.template).resizable()
                .frame(width: size * 0.42, height: size * 0.42).foregroundStyle(.white)
                .shadow(color: .black.opacity(0.25), radius: 3, y: 1)
        }
        .frame(width: size, height: size)
        .clipShape(RoundedRectangle(cornerRadius: size * 0.27, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: size * 0.27, style: .continuous).strokeBorder(.white.opacity(0.35), lineWidth: 0.5))
        .shadow(color: pop.c.opacity(0.45), radius: 9, y: 6)
    }
}

struct InstantCard: View {
    let capture: () -> Void
    var body: some View {
        Button(action: { Haptic.tap(); capture() }) {
            ZStack(alignment: .topLeading) {
                SceneImage(name: "instant_card")
                LinearGradient(colors: [Color(hex: "#2A1A0E").opacity(0.55), .clear], startPoint: .leading, endPoint: .trailing)
                FallingLeaves()
                VStack(alignment: .leading, spacing: 0) {
                    Text("Instant").font(.serif(23, .bold).italic()).foregroundStyle(.white)
                    Text("Catch a line before it flies away.").font(.serifItalic(14)).foregroundStyle(.white.opacity(0.88))
                    Spacer(minLength: 14)
                    Text("Capture an idea…")
                        .font(.serifItalic(17)).foregroundStyle(.white.opacity(0.92))
                        .padding(.horizontal, 15)
                        .frame(width: 218, height: 40, alignment: .leading)
                        .background(RoundedRectangle(cornerRadius: 13, style: .continuous).fill(.white.opacity(0.16)))
                        .overlay(RoundedRectangle(cornerRadius: 13, style: .continuous).strokeBorder(.white.opacity(0.4), lineWidth: 1))
                }
                .padding(.horizontal, 16).padding(.top, 14).padding(.bottom, 14)
            }
            .frame(height: 134)
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
            .shadow(color: Color(hex: "#9A4E16").opacity(0.35), radius: 14, y: 10)
        }
        .buttonStyle(PressStyle(scale: 0.98))
        .accessibilityLabel("Capture an idea")
    }
}
struct FallingLeaves: View {
    private let leaves: [(x: CGFloat, delay: Double, dur: Double, color: String, rot: Double)] = [
        (0.12, 0, 9, "#E9A15A", 20), (0.38, 2.5, 11, "#C9573A", -30), (0.62, 1.2, 10, "#F2C46D", 40), (0.80, 4, 12, "#9AB36A", -10), (0.25, 6, 10.5, "#E58B4A", 25)]
    var body: some View {
        TimelineView(.animation) { tl in
            GeometryReader { g in
                let t = tl.date.timeIntervalSinceReferenceDate
                ForEach(leaves.indices, id: \.self) { i in
                    let l = leaves[i]
                    let p = ((t + l.delay).truncatingRemainder(dividingBy: l.dur)) / l.dur
                    LeafShape()
                        .fill(Color(hex: l.color))
                        .frame(width: 9, height: 13)
                        .rotationEffect(.degrees(l.rot + p * 260))
                        .position(x: g.size.width * l.x + sin(p * .pi * 3) * 18, y: -12 + p * (g.size.height + 24))
                        .opacity(p < 0.1 ? p * 10 : (p > 0.85 ? (1 - p) / 0.15 : 0.9))
                }
            }
        }
        .allowsHitTesting(false)
    }
}

struct LeafShape: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: r.midX, y: r.minY))
        p.addQuadCurve(to: CGPoint(x: r.midX, y: r.maxY), control: CGPoint(x: r.maxX + r.width * 0.3, y: r.midY))
        p.addQuadCurve(to: CGPoint(x: r.midX, y: r.minY), control: CGPoint(x: r.minX - r.width * 0.3, y: r.midY))
        return p
    }
}
