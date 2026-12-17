import SwiftUI

struct PoemPostView: View {
    let postID: String
    @EnvironmentObject var ex: ExploreStore
    @Environment(\.theme) var theme
    @Environment(\.dismiss) var dismiss
    @State private var comments = false
    var body: some View {
        if let p = ex.posts[postID] {
            VStack(spacing: 0) {
                ZStack {
                    Text(p.pot == 1 ? "Poem of the Day" : "Poem").font(.sf(17, .semibold))
                    HStack { BackButton { dismiss() }; Spacer() }
                }.padding(.horizontal, 16).padding(.top, 6)
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 12) {
                        PostHeader(post: p)
                        PoemCardFace(post: p, height: 480)
                        ActionBar(post: p, comments: $comments)
                        VStack(alignment: .leading, spacing: 4) {
                            (Text(p.n).font(.sf(14, .semibold)) + Text(" " + p.cap + " ").font(.sf(14)) + Text(p.tags).font(.sf(14)).foregroundColor(theme.tint))
                            Text("\(p.time) · \(p.read) READS").font(.sf(11, .medium)).tracking(0.6).foregroundStyle(theme.label2)
                        }
                    }.padding(.horizontal, 20).padding(.top, 10).padding(.bottom, 120)
                }
            }
            .background(theme.bg)
            .sheet(isPresented: $comments) { CommentsSheet(postID: p.id).presentationDetents([.medium, .large]).presentationCornerRadius(28) }
        }
    }
}

struct ReaderView: View {
    let startID: String
    let fixedTitle: String
    @EnvironmentObject var ex: ExploreStore
    @EnvironmentObject var router: Router
    @Environment(\.dismiss) var dismiss
    @State private var items: [ReaderItem] = []
    @State private var comments: String?

    struct ReaderItem: Identifiable { let id = UUID(); let post: Post?; let check: (String, String)? }

    var body: some View {
        ZStack(alignment: .top) {
            Color.black.ignoresSafeArea()
            ScrollView(.vertical, showsIndicators: false) {
                LazyVStack(spacing: 0) {
                    ForEach(items) { it in
                        Group {
                            if let p = it.post { ReaderPage(post: p, comments: { comments = p.id }) }
                            else if let c = it.check { checkPage(c) }
                        }
                        .containerRelativeFrame([.horizontal, .vertical])
                        .onAppear { if it.id == items.last?.id || items.suffix(3).contains(where: { $0.id == it.id }) { if fixedTitle.isEmpty { more() } } }
                    }
                }
                .scrollTargetLayout()
            }
            .scrollTargetBehavior(.paging)
            .ignoresSafeArea()
            HStack {
                Button { dismiss() } label: {
                    Image(systemName: "chevron.left").font(.system(size: 18, weight: .semibold)).foregroundStyle(.white)
                        .frame(width: 40, height: 40).background(Circle().fill(.white.opacity(0.18)))
                }
                Spacer()
                Text(fixedTitle.isEmpty ? "For you" : fixedTitle).font(.sf(17, .semibold)).foregroundStyle(.white)
                Spacer()
                Color.clear.frame(width: 40, height: 40)
            }.padding(.horizontal, 16).padding(.top, 4)
        }
        .onAppear(perform: start)
        .onAppear { router.hideTabBar = true }
        .onDisappear { router.hideTabBar = false; PoemVoice.shared.stop() }
        .sheet(item: Binding(get: { comments.map(IDBox.init) }, set: { comments = $0?.id })) { b in
            CommentsSheet(postID: b.id).presentationDetents([.medium, .large]).presentationCornerRadius(28)
        }
    }

    private func start() {
        guard items.isEmpty else { return }
        let pl = ex.pool(ex.genre)
        var seq: [Post]
        if startID == "__more" { seq = pl.shuffled() }
        else if let k = pl.firstIndex(where: { $0.id == startID }) { seq = Array(pl[k...] + pl[..<k]) }
        else if let p = ex.posts[startID] { seq = [p] + pl.filter { $0.id != startID } }
        else { seq = pl }
        add(seq)
    }
    private func add(_ list: [Post]) {
        var count = items.filter { $0.post != nil }.count
        for p in list {
            items.append(ReaderItem(post: p, check: nil)); count += 1
            if count % 10 == 0 { items.append(ReaderItem(post: nil, check: ("\(count) poems read", "A good place to pause and breathe. Or keep going, there’s always another."))) }
        }
    }
    private func more() {
        var next = ex.pool("All").shuffled()
        if next.first?.id == items.last?.post?.id, !next.isEmpty { next.append(next.removeFirst()) }
        add(next)
    }
    private func checkPage(_ c: (String, String)) -> some View {
        VStack(spacing: 14) {
            Text("❦").font(.serif(30)).foregroundStyle(Color(hex: "#E9CF98"))
            Text(c.0).font(.serif(26, .bold)).foregroundStyle(.white)
            Text(c.1).font(.serifItalic(16)).foregroundStyle(.white.opacity(0.8)).multilineTextAlignment(.center).padding(.horizontal, 40)
            Label("Swipe up to keep reading", systemImage: "chevron.down").font(.sf(13)).foregroundStyle(.white.opacity(0.6)).padding(.top, 20)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(LinearGradient(colors: [Color(hex: "#2A2340"), Color(hex: "#1A1426")], startPoint: .top, endPoint: .bottom))
    }
}

struct ReaderPage: View {
    let post: Post
    let comments: () -> Void
    @EnvironmentObject var ex: ExploreStore
    @EnvironmentObject var router: Router
    @ObservedObject private var voice = PoemVoice.shared
    @State private var burst = false
    @State private var shown = false
    @State private var share = false
    var body: some View {
        let liked = ex.liked.contains(post.id)
        ZStack(alignment: .bottomLeading) {
            SceneImage(name: post.sceneImage).ignoresSafeArea()
            LinearGradient(colors: [.black.opacity(0.2), .black.opacity(0.3), .black.opacity(0.6)], startPoint: .top, endPoint: .bottom)
            VStack(spacing: 18) {
                Text(post.title).font(.sf(13, .semibold)).tracking(2.4).textCase(.uppercase).foregroundStyle(.white.opacity(0.9))
                VStack(spacing: 3) {
                    ForEach(Array(post.lines.enumerated()), id: \.offset) { i, l in
                        Group { if l.isEmpty { Spacer().frame(height: 14) } else { Text(l).font(.serifItalic(22)).foregroundStyle(.white).multilineTextAlignment(.center) } }
                            .opacity(shown ? 1 : 0).offset(y: shown ? 0 : 10)
                            .animation(.easeOut(duration: 0.5).delay(Double(i) * 0.09), value: shown)
                    }
                }
            }
            .padding(.horizontal, 60).frame(maxWidth: .infinity, maxHeight: .infinity)
            VStack(spacing: 22) {
                rail(liked ? "heart.fill" : "heart", ExploreStore.short(ex.likes(post)), tint: liked ? Color(hex: "#FF3B5C") : .white) { ex.toggleLike(post.id) }
                rail("bubble.right", "\(post.cm + ex.addedComments[post.id, default: 0])") { comments() }
                Button { share = true } label: {
                    Image(systemName: "square.and.arrow.up").font(.system(size: 26)).foregroundStyle(.white)
                }
                rail(ex.isSaved(post.id) ? "bookmark.fill" : "bookmark", nil) { ex.toggleSave(post.id) }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
            .padding(.trailing, 14).padding(.bottom, 150)
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 8) {
                    Button { router.push(.profile(post.i)) } label: { HStack(spacing: 8) { Avatar(key: post.i, size: 30); Text(post.n).font(.sf(15, .semibold)) } }
                    if post.i != "me" {
                        Button(ex.following.contains(post.i) ? "Following" : "Follow") { ex.toggleFollow(post.i) }
                            .font(.sf(13, .semibold)).padding(.horizontal, 12).frame(height: 28)
                            .overlay(Capsule().strokeBorder(.white.opacity(0.7)))
                    }
                }
                Text(post.cap).font(.sf(14)).lineLimit(2)
                Button { PoemVoice.shared.toggle(post) } label: {
                    HStack(spacing: 6) { Image(systemName: "music.note"); Text("\(post.n) · Original audio"); EqBars(on: voice.playing == post.id) }
                        .font(.sf(12, .medium)).padding(.horizontal, 12).frame(height: 30).background(Capsule().fill(.black.opacity(0.35)))
                }
            }
            .foregroundStyle(.white).padding(.horizontal, 16).padding(.bottom, 50).padding(.trailing, 70)
            if burst { Image(systemName: "heart.fill").font(.system(size: 110)).foregroundStyle(.white).frame(maxWidth: .infinity, maxHeight: .infinity).transition(.scale.combined(with: .opacity)) }
        }
        .contentShape(Rectangle())
        .onTapGesture(count: 2) {
            if !ex.liked.contains(post.id) { ex.toggleLike(post.id) }
            withAnimation(.spring(response: 0.3, dampingFraction: 0.5)) { burst = true }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.7) { withAnimation { burst = false } }
        }
        .onAppear { shown = true }
        .onDisappear { shown = false }
        .sheet(isPresented: $share) { PoemShareSheet(post: post) }
    }
    private func rail(_ s: String, _ n: String?, tint: Color = .white, _ a: @escaping () -> Void) -> some View {
        Button(action: a) {
            VStack(spacing: 4) {
                Image(systemName: s).font(.system(size: 28)).foregroundStyle(tint).symbolEffect(.bounce, value: s)
                if let n { Text(n).font(.sf(12, .semibold)).foregroundStyle(.white) }
            }
        }
    }
}

struct ProfileView: View {
    let key: String
    @EnvironmentObject var ex: ExploreStore
    @EnvironmentObject var router: Router
    @EnvironmentObject var toaster: Toaster
    @Environment(\.theme) var theme
    @Environment(\.dismiss) var dismiss
    @State private var tab = 0
    @State private var edit = false
    @State private var share = false
    var body: some View {
        if let u = ex.profiles[key] {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 0) {
                    HStack {
                        BackButton { dismiss() }
                        Spacer()
                        if u.own {
                            Button { router.themePicker = true } label: { Image(systemName: "ellipsis").font(.system(size: 18, weight: .bold)).foregroundStyle(theme.label).frame(width: 40, height: 40) }
                        } else {
                            Menu {
                                Button("Share profile") { UIPasteboard.general.string = "https://mypoetry.app/\(u.handle)"; toaster.show("Link copied") }
                                Button("Report", role: .destructive) { toaster.show("Thanks. We’ll take a look.") }
                            } label: { Image(systemName: "ellipsis").font(.system(size: 18, weight: .bold)).foregroundStyle(theme.label).frame(width: 40, height: 40) }
                        }
                    }
                    .padding(.horizontal, 20).padding(.top, 6)

                    HStack(alignment: .center, spacing: 18) {
                        Avatar(key: key, size: 86, ring: true)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(u.name).font(.sf(20, .bold)).foregroundStyle(theme.label)
                            Text(u.handle).font(.sf(14)).foregroundStyle(theme.label2)
                            HStack(spacing: 26) {
                                stat("\(u.posts.count)", "poems"); stat(u.followers, "followers"); stat(u.following, "following")
                            }.padding(.top, 8)
                        }
                    }
                    .padding(.horizontal, 20).padding(.top, 8)

                    HStack(spacing: 4) { Image(systemName: "mappin").font(.system(size: 11)); Text(u.loc).font(.sf(13)) }
                        .foregroundStyle(theme.label).padding(.horizontal, 20).padding(.top, 14)
                    Text(u.bio).font(.sf(13)).foregroundStyle(theme.label2).padding(.horizontal, 20).padding(.top, 3)
                    if u.own {
                        FlowLayout(spacing: 6) {
                            ForEach(u.topics, id: \.self) { t in Text(t).font(.sf(12, .medium)).foregroundStyle(theme.label).padding(.horizontal, 10).frame(height: 26).background(Capsule().fill(theme.fill)) }
                        }.padding(.horizontal, 20).padding(.top, 10)
                        if !u.langs.isEmpty { Text("Writes in " + u.langs.joined(separator: ", ")).font(.sf(12)).foregroundStyle(theme.label2).padding(.horizontal, 20).padding(.top, 8) }
                    }
                    HStack(spacing: 8) {
                        if u.own {
                            Button("Edit profile") { edit = true }.buttonStyle(GrayButton())
                            Button("Share profile") { share = true }.buttonStyle(GrayButton())
                        } else {
                            if ex.following.contains(key) {
                                Button("Following") { ex.toggleFollow(key) }.buttonStyle(GrayButton())
                            } else {
                                Button("Follow") { ex.toggleFollow(key) }.buttonStyle(PrimaryButton(full: true))
                            }
                        }
                    }.padding(.horizontal, 20).padding(.top, 14)

                    if u.own {
                        HStack(spacing: 0) {
                            tabButton(0, "square.grid.3x3"); tabButton(1, "bookmark")
                        }.padding(.top, 16)
                    } else { Divider().padding(.top, 16) }

                    let ids = (u.own && tab == 1) ? ex.saved : u.posts
                    if ids.isEmpty {
                        Text("No saved poems yet.").emptyStyle().padding(.top, 30)
                    }
                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 2), GridItem(.flexible(), spacing: 2)], spacing: 2) {
                        ForEach(ids, id: \.self) { id in
                            if let p = ex.posts[id] {
                                Button { router.push(.reader(id, u.name)) } label: { GridTile(post: p) }.buttonStyle(.plain)
                            }
                        }
                    }
                    .padding(.bottom, 120)
                }
            }
            .background(theme.bg)
            .sheet(isPresented: $edit) { EditProfileSheet().presentationDetents([.large]).presentationCornerRadius(28) }
            .sheet(isPresented: $share) { ShareProfileSheet().presentationDetents([.fraction(0.88)]).presentationCornerRadius(28) }
        }
    }
    private func stat(_ v: String, _ l: String) -> some View {
        VStack(alignment: .leading, spacing: 0) { Text(v).font(.sf(16, .bold)).foregroundStyle(theme.label); Text(l).font(.sf(12)).foregroundStyle(theme.label2) }
    }
    private func tabButton(_ i: Int, _ s: String) -> some View {
        Button { withAnimation { tab = i } } label: {
            VStack(spacing: 8) {
                Image(systemName: s).font(.system(size: 19)).foregroundStyle(tab == i ? theme.label : theme.label2)
                Rectangle().fill(tab == i ? theme.label : theme.sep).frame(height: tab == i ? 1.5 : 0.5)
            }.frame(maxWidth: .infinity)
        }
    }
}

struct GrayButton: ButtonStyle {
    @Environment(\.theme) var theme
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.font(.sf(14, .semibold)).foregroundStyle(theme.label)
            .frame(maxWidth: .infinity).frame(height: 36)
            .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(theme.fill))
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
    }
}

struct EditProfileSheet: View {
    @EnvironmentObject var ex: ExploreStore
    @EnvironmentObject var store: Store
    @EnvironmentObject var toaster: Toaster
    @Environment(\.theme) var theme
    @Environment(\.dismiss) var dismiss
    @State private var name = ""
    @State private var user = ""
    @State private var bio = ""
    @State private var loc = ""
    @State private var topics: [String] = []
    @State private var langs: [String] = []
    @State private var bg = 0
    @State private var startBg = 0
    @State private var photoSheet = false
    @State private var confirmDiscard = false
    @State private var userError: String?

    private let ink = Color(hex: "#2B211B")
    private var dirty: Bool {
        let u = ex.me
        return name.trimmingCharacters(in: .whitespaces) != u.name || "@" + user.trimmingCharacters(in: .whitespaces) != u.handle
            || bio.trimmingCharacters(in: .whitespaces) != u.bio || loc.trimmingCharacters(in: .whitespaces) != u.loc
            || bg != startBg || topics != u.topics || langs != u.langs
    }
    private var valid: Bool { !name.trimmingCharacters(in: .whitespaces).isEmpty && user.count >= 3 && userError == nil }

    var body: some View {
        VStack(spacing: 0) {
            SheetGrab()
            ZStack {
                Text("Edit profile").font(.sf(17, .semibold)).foregroundStyle(ink)
                HStack {
                    Button("Cancel") { if dirty { confirmDiscard = true } else { dismiss() } }
                        .font(.sf(17)).foregroundStyle(ink)
                    Spacer()
                    Button("Done") { save() }
                        .font(.sf(17, .semibold))
                        .foregroundStyle(dirty && valid ? theme.tint : Color(hex: "#D3C7BC"))
                        .disabled(!(dirty && valid))
                }
            }
            .padding(.horizontal, 22).padding(.top, 12).padding(.bottom, 8)

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 0) {
                    VStack(spacing: 12) {
                        Button { photoSheet = true } label: { Avatar(key: "me", size: 86, ring: true) }.buttonStyle(.press)
                        Button("Change photo") { photoSheet = true }.font(.sf(16, .semibold)).foregroundStyle(theme.tint)
                    }
                    .frame(maxWidth: .infinity).padding(.top, 14).padding(.bottom, 18)

                    line
                    field("Name") { TextField("Your name", text: limit($name, 30)).textContentType(.name) }
                    line
                    field("Username") {
                        HStack(spacing: 0) {
                            Text("@").foregroundStyle(ink)
                            TextField("username", text: Binding(get: { user }, set: { v in
                                user = String(v.lowercased().filter { $0.isLetter || $0.isNumber || $0 == "_" || $0 == "." }.prefix(24))
                                userError = user.count < 3 && !user.isEmpty ? "Use at least 3 letters or numbers." : nil
                            }))
                            .textInputAutocapitalization(.never).autocorrectionDisabled()
                        }
                    }
                    if let userError { Text(userError).font(.sf(12)).foregroundStyle(Color(hex: "#B3261E")).padding(.leading, 104).padding(.bottom, 6) }
                    line
                    field("Bio", top: true) {
                        TextField("A line about your poems", text: limit($bio, 150), axis: .vertical).lineLimit(3...5)
                    }
                    .frame(minHeight: 100, alignment: .top)
                    line
                    Text("\(bio.count) / 150").font(.sf(13).monospacedDigit()).foregroundStyle(Color(hex: "#8A7262"))
                        .frame(maxWidth: .infinity, alignment: .trailing).padding(.top, 6)
                    field("Location") { TextField("City", text: limit($loc, 30)) }
                    line

                    HStack(alignment: .firstTextBaseline, spacing: 10) {
                        Text("I write about").font(.sf(17, .semibold)).foregroundStyle(ink)
                        Text("pick up to 5").font(.sf(14)).foregroundStyle(Color(hex: "#8A7262"))
                    }
                    .padding(.top, 26).padding(.bottom, 10)
                    FlowLayout(spacing: 10, lineSpacing: 10) {
                        ForEach(ExploreStore.topics, id: \.self) { t in
                            chip(t, on: topics.contains(t)) {
                                if let i = topics.firstIndex(of: t) { topics.remove(at: i) }
                                else if topics.count < 5 { topics.append(t) } else { toaster.show("Pick up to 5") }
                            }
                        }
                    }
                    Text("I write in").font(.sf(17, .semibold)).foregroundStyle(ink).padding(.top, 26).padding(.bottom, 10)
                    FlowLayout(spacing: 10, lineSpacing: 10) {
                        ForEach(ExploreStore.langs, id: \.self) { t in
                            chip(t, on: langs.contains(t)) { if let i = langs.firstIndex(of: t) { langs.remove(at: i) } else { langs.append(t) } }
                        }
                    }
                    Text("Your name, username, bio and topics are visible to everyone on My Poetry.")
                        .font(.sf(14)).foregroundStyle(Color(hex: "#8A7262")).padding(.top, 28)
                }
                .padding(.horizontal, 22).padding(.bottom, 40)
            }
            .scrollDismissesKeyboard(.interactively)
        }
        .background(Color.white)
        .interactiveDismissDisabled(dirty)
        .onAppear {
            let u = ex.me
            name = u.name; user = String(u.handle.dropFirst()); bio = u.bio; loc = u.loc; topics = u.topics; langs = u.langs
            bg = ex.meBg; startBg = ex.meBg
        }
        .onChange(of: bg) { _, v in ex.meBg = v }
        .sheet(isPresented: $photoSheet) {
            ProfilePhotoSheet(bg: $bg).presentationDetents([.height(330)]).presentationCornerRadius(28)
        }
        .confirmationDialog("Discard changes?", isPresented: $confirmDiscard, titleVisibility: .visible) {
            Button("Discard changes", role: .destructive) { ex.meBg = startBg; dismiss() }
            Button("Keep editing", role: .cancel) {}
        } message: { Text("Your edits to the profile won’t be saved.") }
    }

    private var line: some View { Rectangle().fill(Color(hex: "#3C3C43").opacity(0.15)).frame(height: 0.5) }
    private func field<V: View>(_ label: String, top: Bool = false, @ViewBuilder _ c: () -> V) -> some View {
        HStack(alignment: top ? .top : .center, spacing: 0) {
            Text(label).font(.sf(17, .medium)).foregroundStyle(ink).frame(width: 104, alignment: .leading)
            c().font(.sf(17)).foregroundStyle(ink)
        }
        .padding(.vertical, 14)
        .frame(minHeight: 58)
    }
    private func limit(_ b: Binding<String>, _ n: Int) -> Binding<String> {
        Binding(get: { b.wrappedValue }, set: { b.wrappedValue = String($0.prefix(n)) })
    }
    private func chip(_ t: String, on: Bool, _ a: @escaping () -> Void) -> some View {
        Button(action: a) {
            Text(t).font(.sf(16)).foregroundStyle(on ? Color(hex: "#FFFDF9") : ink)
                .padding(.horizontal, 15).frame(height: 40)
                .background(Capsule().fill(on ? theme.tint : theme.fill))
        }.buttonStyle(.press)
    }
    private func save() {
        ex.profiles["me"]?.name = name.trimmingCharacters(in: .whitespaces)
        ex.profiles["me"]?.handle = "@" + user.trimmingCharacters(in: .whitespaces)
        ex.profiles["me"]?.bio = bio.trimmingCharacters(in: .whitespaces)
        ex.profiles["me"]?.loc = loc.trimmingCharacters(in: .whitespaces)
        ex.profiles["me"]?.topics = topics; ex.profiles["me"]?.langs = langs
        ex.meBg = bg
        store.author = name.trimmingCharacters(in: .whitespaces)
        store.firstName = store.author.components(separatedBy: " ").first ?? store.author
        Haptic.success(); toaster.show("Profile updated"); dismiss()
    }
}
struct ProfilePhotoSheet: View {
    @Binding var bg: Int
    @EnvironmentObject var toaster: Toaster
    @Environment(\.theme) var theme
    @Environment(\.dismiss) var dismiss
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            SheetGrab().frame(maxWidth: .infinity)
            HStack {
                Text("Profile photo").font(.sf(17, .semibold))
                Spacer()
                CircleButton(system: "xmark", size: 30, iconSize: 12) { dismiss() }
            }
            Text("BACKGROUND COLOUR").font(.sf(12.5, .medium)).tracking(0.5).foregroundStyle(Color(hex: "#8E8279"))
            HStack(spacing: 12) {
                ForEach(ExploreStore.meBackgrounds.indices, id: \.self) { i in
                    Button { bg = i } label: {
                        Circle().fill(LinearGradient(colors: ExploreStore.meBackgrounds[i].map { Color(hex: $0) }, startPoint: .topLeading, endPoint: .bottomTrailing))
                            .frame(width: 40, height: 40)
                            .overlay(Circle().strokeBorder(bg == i ? theme.tint : .clear, lineWidth: 2.5).padding(-4))
                    }.buttonStyle(.plain)
                }
            }
            VStack(spacing: 0) {
                Button { toaster.show("Photo library (demo)") } label: {
                    HStack { Text("Choose from library"); Spacer(); Image(systemName: "photo") }.padding(.horizontal, 14).frame(height: 48)
                }
                Rectangle().fill(Color(hex: "#3C3C43").opacity(0.15)).frame(height: 0.5).padding(.leading, 14)
                Button { toaster.show("Camera (demo)") } label: {
                    HStack { Text("Take photo"); Spacer(); Image(systemName: "person") }.padding(.horizontal, 14).frame(height: 48)
                }
            }
            .font(.sf(16)).foregroundStyle(Color(hex: "#2B211B"))
            .background(RoundedRectangle(cornerRadius: 12).fill(theme.fill))
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 20)
        .background(Color.white)
    }
}

struct ShareProfileSheet: View {
    @EnvironmentObject var ex: ExploreStore
    @EnvironmentObject var toaster: Toaster
    @Environment(\.theme) var theme
    @Environment(\.dismiss) var dismiss
    @State private var th = 0
    static let themes = [["#76513E", "#C79A74"], ["#2C3E66", "#7B9CFF"], ["#7A2E4A", "#F28B9B"], ["#1F5C4A", "#7FC8A9"], ["#2B211B", "#8A6A55"]]

    private var link: URL { URL(string: "https://mypoetry.app/" + ex.me.handle.dropFirst())! }

    var body: some View {
        let t = Self.themes[th]
        VStack(spacing: 0) {
            SheetGrab()
            ZStack {
                Text("Share profile").font(.sf(19, .semibold)).foregroundStyle(Color(hex: "#2B211B"))
                HStack {
                    CircleButton(system: "xmark", size: 40, iconSize: 15) { dismiss() }
                    Spacer()
                    Button { withAnimation(.snappy) { th = (th + 1) % Self.themes.count } } label: {
                        HStack(spacing: 7) {
                            Circle().fill(Color(hex: t[1])).frame(width: 18, height: 18).overlay(Circle().strokeBorder(.white, lineWidth: 2))
                            Text("Colour").font(.sf(15, .semibold)).foregroundStyle(Color(hex: "#5A4537"))
                        }
                        .padding(.horizontal, 12).frame(height: 36).background(Capsule().fill(theme.fill))
                    }.accessibilityLabel("Change card colour")
                }
            }
            .padding(.horizontal, 20).padding(.top, 10)

            ProfileCodeCard(handle: ex.me.handle, name: ex.me.name, color: Color(hex: t[0]))
                .padding(.top, 22)

            Text("Show this code to a friend, or send your link,\nso they can read your poems.")
                .font(.sf(15)).foregroundStyle(Color(hex: "#7A6658")).multilineTextAlignment(.center).lineSpacing(3)
                .padding(.top, 22)

            Spacer(minLength: 16)

            HStack(spacing: 12) {
                ShareLink(item: link, subject: Text(ex.me.name), message: Text("Read my poems on My Poetry")) {
                    action("square.and.arrow.up", "Share profile")
                }
                Button { UIPasteboard.general.url = link; Haptic.success(); toaster.show("Link copied") } label: { action("link", "Copy link") }
                if let img = downloadImage(t) {
                    ShareLink(item: Image(uiImage: img), preview: SharePreview("\(ex.me.handle) · My Poetry", image: Image(uiImage: img))) {
                        action("photo", "Download")
                    }
                }
            }
            .buttonStyle(.plain)
            .padding(.horizontal, 20).padding(.bottom, 16)
        }
        .background(Color.white)
    }

    private func action(_ s: String, _ l: String) -> some View {
        VStack(spacing: 10) {
            Image(systemName: s).font(.system(size: 22)).foregroundStyle(theme.tint)
            Text(l).font(.sf(15, .semibold)).foregroundStyle(theme.tint)
        }
        .frame(maxWidth: .infinity).frame(height: 88)
        .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(theme.fill))
    }
    @MainActor private func downloadImage(_ t: [String]) -> UIImage? {
        let v = ZStack {
            LinearGradient(colors: [Color(hex: t[0]), Color(hex: t[1])], startPoint: .topLeading, endPoint: .bottomTrailing)
            ProfileCodeCard(handle: ex.me.handle, name: ex.me.name, color: Color(hex: t[0]), shadow: false)
        }
        .frame(width: 360, height: 450)
        .environmentObject(ex)
        let r = ImageRenderer(content: v); r.scale = 3
        return r.uiImage
    }
}

struct ProfileCodeCard: View {
    let handle: String
    let name: String
    let color: Color
    var shadow = true
    var body: some View {
        VStack(spacing: 4) {
            ZStack {
                ProfileCode(text: handle, color: color).frame(width: 210, height: 210)
                Avatar(key: "me", size: 62)
            }
            Text(handle).font(.sf(20, .bold)).foregroundStyle(color).padding(.top, 18)
            Text(name).font(.sf(14)).foregroundStyle(Color(hex: "#7A6658"))
        }
        .padding(.horizontal, 30).padding(.top, 26).padding(.bottom, 22)
        .background(RoundedRectangle(cornerRadius: 30, style: .continuous).fill(.white))
        .overlay(RoundedRectangle(cornerRadius: 30, style: .continuous).strokeBorder(Color(hex: "#342820").opacity(0.07)))
        .shadow(color: .black.opacity(shadow ? 0.12 : 0), radius: 20, y: 12)
    }
}
struct ProfileCode: View {
    let text: String
    let color: Color
    var body: some View {
        Canvas { ctx, size in
            let n = 25.0, u = size.width / n
            var h: UInt32 = 7
            for c in text.unicodeScalars { h = h &* 31 &+ UInt32(c.value) }
            var seed = Double(h) + 11
            func r() -> Double { seed = (seed * 9301 + 49297).truncatingRemainder(dividingBy: 233280); return seed / 233280 }
            func finder(_ x: Int, _ y: Int) -> Bool { (x < 8 && y < 8) || (x >= 25 - 8 && y < 8) || (x < 8 && y >= 25 - 8) }
            for y in 0..<25 { for x in 0..<25 {
                let v = r()
                if finder(x, y) || (x >= 8 && x <= 16 && y >= 8 && y <= 16) { continue }
                let on = (y == 6 || x == 6) ? (x + y) % 2 == 0 : v > 0.5
                if on {
                    let c = CGPoint(x: (Double(x) + 0.5) * u, y: (Double(y) + 0.5) * u)
                    ctx.fill(Path(ellipseIn: CGRect(x: c.x - 0.43 * u, y: c.y - 0.43 * u, width: 0.86 * u, height: 0.86 * u)), with: .color(color))
                }
            } }
            for (fx, fy) in [(0.0, 0.0), (n - 7, 0.0), (0.0, n - 7)] {
                let outer = CGRect(x: (fx + 0.5) * u, y: (fy + 0.5) * u, width: 6 * u, height: 6 * u)
                ctx.stroke(Path(roundedRect: outer, cornerRadius: 1.8 * u), with: .color(color), lineWidth: u)
                ctx.fill(Path(roundedRect: CGRect(x: (fx + 2) * u, y: (fy + 2) * u, width: 3 * u, height: 3 * u), cornerRadius: 0.9 * u), with: .color(color))
            }
        }
    }
}

struct ThemePickerSheet: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) var dismiss
    var body: some View {
        let theme = store.theme
        VStack(alignment: .leading, spacing: 0) {
            Capsule().fill(theme.fill2).frame(width: 38, height: 5).frame(maxWidth: .infinity).padding(.top, 8).padding(.bottom, 14)
            HStack {
                Text("Theme").font(.sf(20, .bold)).tracking(-0.4)
                Spacer()
                Button { dismiss() } label: { Image(systemName: "xmark").font(.system(size: 12, weight: .bold)).foregroundStyle(theme.label2).frame(width: 30, height: 30).background(Circle().fill(theme.fill)) }
            }
            Text("Choose how My Poetry, Explore and Learn look.").font(.sf(13)).foregroundStyle(theme.label2).padding(.top, 4).padding(.bottom, 16)
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                ForEach(AppTheme.all) { t in
                    Button { withAnimation { store.themeID = t.id } } label: {
                        VStack(alignment: .leading, spacing: 2) {
                            preview(t)
                            Text(t.name).font(.sf(15, .semibold)).foregroundStyle(theme.label).padding(.top, 8)
                            Text(t.detail).font(.sf(12)).foregroundStyle(theme.label2)
                        }
                    }.buttonStyle(.press)
                }
            }
            Button("Done") { dismiss() }.buttonStyle(PrimaryButton(full: true)).padding(.top, 20)
        }
        .padding(.horizontal, 20).padding(.bottom, 20)
        .background(theme.card)
        .environment(\.theme, theme)
    }
    private func preview(_ t: AppTheme) -> some View {
        let on = store.themeID == t.id
        return ZStack(alignment: .topLeading) {
            t.bg
            RoundedRectangle(cornerRadius: 5).fill(Color(hex: "#28190F").opacity(0.8)).frame(width: 70, height: 9).offset(x: 12, y: 12)
            RoundedRectangle(cornerRadius: 8).fill(t.fill).frame(height: 16).padding(.horizontal, 12).offset(y: 30)
            HStack(spacing: 8) {
                RoundedRectangle(cornerRadius: 12).fill(LinearGradient(colors: [Color(hex: "#3B2418"), Color(hex: "#9C6B2F"), Color(hex: "#E2B36A")], startPoint: .topLeading, endPoint: .bottomTrailing))
                RoundedRectangle(cornerRadius: 12).fill(LinearGradient(colors: [Color(hex: "#18132E"), Color(hex: "#7356A8")], startPoint: .top, endPoint: .bottom)).frame(width: 46)
            }.frame(height: 46).padding(.horizontal, 12).offset(y: 54)
            VStack { Spacer()
                HStack(spacing: 0) {
                    ForEach(0..<3) { i in Capsule().fill(i == 0 ? t.tint.opacity(0.16) : .clear).overlay(Circle().fill(i == 0 ? t.tint : t.tint.opacity(0.45)).frame(width: 8, height: 8)) }
                }.padding(3).frame(height: 30).background(Capsule().fill(t.card)).shadow(color: .black.opacity(0.2), radius: 4, y: 3).padding(10)
            }
            if on {
                Image(systemName: "checkmark").font(.system(size: 11, weight: .bold)).foregroundStyle(.white).frame(width: 22, height: 22).background(Circle().fill(t.tint))
                    .frame(maxWidth: .infinity, alignment: .trailing).padding(10)
            }
        }
        .frame(height: 150)
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).strokeBorder(on ? t.tint : .black.opacity(0.07), lineWidth: on ? 2.5 : 1))
    }
}
