import SwiftUI
struct ScreenHeader<Trailing: View>: View {
    let title: String
    var trailing: Trailing
    @Environment(\.dismiss) var dismiss
    init(_ title: String, @ViewBuilder trailing: () -> Trailing) {
        self.title = title; self.trailing = trailing()
    }
    var body: some View {
        HStack(spacing: 14) {
            BackButton { dismiss() }
            Text(title).font(.sf(30, .bold)).tracking(-0.5).foregroundStyle(Palette.ink).lineLimit(1)
            Spacer(minLength: 8)
            trailing
        }
        .padding(.horizontal, 16).padding(.top, 6).padding(.bottom, 8)
    }
}

extension ScreenHeader where Trailing == EmptyView {
    init(_ title: String) { self.init(title) { EmptyView() } }
}

struct RecentsView: View {
    @EnvironmentObject var store: Store
    @EnvironmentObject var router: Router
    @Environment(\.theme) var theme
    @State private var q = ""
    var body: some View {
        VStack(spacing: 0) {
            ScreenHeader("Recents")
            SearchField(placeholder: "Search your poems", text: $q).padding(.horizontal, 16).padding(.bottom, 10)
            ScrollView(showsIndicators: false) {
                let all = store.recents
                let l = all.filter { q.isEmpty || store.matches($0, q) }
                if all.isEmpty {
                    VStack(spacing: 10) {
                        Image(systemName: "doc.text").font(.system(size: 40, weight: .light)).foregroundStyle(theme.label2)
                        Text("Nothing here yet").font(.sf(18, .semibold))
                        Text("Every poem you start is saved here automatically, so you can come back to it later.")
                            .font(.sf(14)).foregroundStyle(theme.label2).multilineTextAlignment(.center)
                        Button("Start a Poem") { router.openEditor() }.buttonStyle(PrimaryButton())
                    }.padding(40)
                } else if l.isEmpty {
                    Text("No poems match “\(q)”.\nTry a title, a line or a collection name.").emptyStyle()
                } else {
                    LazyVStack(spacing: 12) { ForEach(l) { RecentCard(poem: $0) } }
                        .padding(.horizontal, 16).padding(.top, 4).padding(.bottom, 120)
                }
            }
            .scrollDismissesKeyboard(.immediately)
        }
        .background(theme.bg)
    }
}

struct ShelfView: View {
    @EnvironmentObject var store: Store
    @EnvironmentObject var router: Router
    @Environment(\.theme) var theme
    @State private var newCol = false
    @State private var name = ""
    var body: some View {
        VStack(spacing: 0) {
            ScreenHeader("Collections") {
                CircleButton(system: "plus", size: 40, iconSize: 18) { newCol = true }
            }
            ScrollView(showsIndicators: false) {
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 14), GridItem(.flexible(), spacing: 14)], spacing: 14) {
                    ForEach(store.userCollections, id: \.self) { c in
                        Button { Haptic.tap(); router.push(.book(c)) } label: { ShelfTile(collection: c) }.buttonStyle(.press)
                    }
                }
                .padding(.horizontal, 16).padding(.top, 10)

                Text("Captured elsewhere").font(.sf(13, .medium)).foregroundStyle(theme.label2)
                    .frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, 20).padding(.top, 24).padding(.bottom, 8)
                VStack(spacing: 0) {
                    ListRow(icon: Image("tile_instant"), title: "Instants",
                            sub: "\(store.instants.count) \(store.instants.count == 1 ? "idea" : "ideas") captured on the go") { router.push(.systemCollection("Instant")) }
                    Divider().padding(.leading, 64)
                    let n = store.myWords.count
                    ListRow(icon: Image("icon_mywords"), title: "My Words",
                            sub: n > 0 ? "\(n) \(n == 1 ? "word or line" : "words and lines") of your own" : "Your own free space for words") { router.push(.systemCollection("Notebook")) }
                }
                .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(theme.card))
                .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(theme.sep))
                .padding(.horizontal, 16).padding(.bottom, 120)
            }
        }
        .background(theme.bg)
        .alert("New Collection", isPresented: $newCol) {
            TextField("Name", text: $name)
            Button("Cancel", role: .cancel) { name = "" }
            Button("Create") { _ = store.newCollection(name); name = "" }
        } message: { Text("Give your collection a name.") }
    }
}

struct ShelfTile: View {
    let collection: String
    @EnvironmentObject var store: Store
    var body: some View {
        let pop = store.popOf(collection)
        let n = store.count(in: collection)
        ZStack(alignment: .bottomLeading) {
            SceneImage(name: store.sceneFor(collection))
            LinearGradient(colors: [.clear, .black.opacity(0.45)], startPoint: .center, endPoint: .bottom)
            VStack(alignment: .leading) {
                Image(store.tileIcon(collection)).renderingMode(.template).resizable().frame(width: 15, height: 15)
                    .foregroundStyle(.white).frame(width: 28, height: 28)
                    .background(Circle().fill(.white.opacity(0.22)))
                    .overlay(Circle().strokeBorder(.white.opacity(0.4), lineWidth: 0.5))
                Spacer()
                Text(collection).font(.sf(15, .semibold)).foregroundStyle(.white)
                Text("\(n) \(n == 1 ? "poem" : "poems")").font(.sf(12)).foregroundStyle(.white.opacity(0.85))
            }
            .padding(10)
        }
        .frame(height: 150)
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .shadow(color: pop.c.opacity(0.4), radius: 10, y: 8)
    }
}

struct ListRow: View {
    let icon: Image
    let title: String
    let sub: String
    let action: () -> Void
    @Environment(\.theme) var theme
    var body: some View {
        Button { Haptic.tap(); action() } label: {
            HStack(spacing: 14) {
                icon.renderingMode(.template).resizable().frame(width: 18, height: 18).foregroundStyle(theme.tint)
                    .frame(width: 34, height: 34).background(RoundedRectangle(cornerRadius: 9, style: .continuous).fill(theme.fill))
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(.sf(17, .semibold)).foregroundStyle(theme.label)
                    Text(sub).font(.sf(13)).foregroundStyle(theme.label2)
                }
                Spacer()
                Image(systemName: "chevron.right").font(.system(size: 15, weight: .semibold)).foregroundStyle(theme.label2.opacity(0.6))
            }
            .padding(.horizontal, 14).padding(.vertical, 12)
            .contentShape(Rectangle())
        }.buttonStyle(.plain)
    }
}

struct PrimaryButton: ButtonStyle {
    @Environment(\.theme) var theme
    var full = false
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.sf(16, .semibold)).foregroundStyle(theme.onTint)
            .padding(.horizontal, 20).frame(height: 46)
            .frame(maxWidth: full ? .infinity : nil)
            .background(Capsule().fill(theme.tint))
            .shadow(color: theme.tint.opacity(0.55), radius: 9, y: 8)
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
    }
}

struct TintedButton: ButtonStyle {
    @Environment(\.theme) var theme
    var full = false
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.sf(16, .semibold)).foregroundStyle(theme.tint)
            .padding(.horizontal, 20).frame(height: 46)
            .frame(maxWidth: full ? .infinity : nil)
            .background(Capsule().fill(theme.tint.opacity(0.12)))
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
    }
}
