import SwiftUI
import AVFoundation

@MainActor
final class PoemVoice: ObservableObject {
    static let shared = PoemVoice()
    @Published var playing: String?
    private let synth = AVSpeechSynthesizer()
    private var delegate: Delegate?
    final class Delegate: NSObject, AVSpeechSynthesizerDelegate {
        let done: () -> Void
        init(_ d: @escaping () -> Void) { done = d }
        func speechSynthesizer(_ s: AVSpeechSynthesizer, didFinish u: AVSpeechUtterance) { DispatchQueue.main.async(execute: done) }
    }
    func toggle(_ p: Post) {
        if playing == p.id { stop(); return }
        stop()
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .spokenAudio)
        let u = AVSpeechUtterance(string: p.title + ". " + p.lines.joined(separator: "\n"))
        u.voice = AVSpeechSynthesisVoice(language: "en-IN"); u.rate = 0.42
        delegate = Delegate { [weak self] in self?.playing = nil }
        synth.delegate = delegate
        synth.speak(u); playing = p.id
    }
    func stop() { synth.stopSpeaking(at: .immediate); playing = nil }
}

struct ExploreView: View {
    @EnvironmentObject var ex: ExploreStore
    @EnvironmentObject var router: Router
    @Environment(\.theme) var theme
    @State private var q = ""

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 0) {
                GreetingHeader(title: "Explore").padding(.top, 8)
                SearchField(placeholder: "Search poems, words, forms", text: $q).padding(.top, 14)
                if q.isEmpty {
                    genreChips.padding(.top, 14)
                    Text("Picked for you").font(.sf(22, .bold)).tracking(-0.4).foregroundStyle(Palette.ink).padding(.top, 22)
                    picks.padding(.top, 12)
                    Text("Today’s Feed").font(.sf(22, .bold)).tracking(-0.4).foregroundStyle(Palette.ink).padding(.top, 18)
                    LazyVStack(spacing: 26) {
                        ForEach(ex.pool(ex.genre)) { p in FeedPost(post: p) }
                        Button { router.push(.reader("__more", "")) } label: {
                            HStack { Text("Keep reading"); Image(systemName: "arrow.right") }
                        }.buttonStyle(TintedButton(full: true))
                    }
                    .padding(.top, 14)
                } else {
                    searchResults.padding(.top, 16)
                }
            }
            .padding(.horizontal, 20).padding(.bottom, 130)
        }
        .scrollDismissesKeyboard(.immediately)
        .background(theme.bg)
    }

    private var genreChips: some View {
        HStack(spacing: 8) {
            ForEach(ExploreStore.genres, id: \.self) { g in
                Button { withAnimation(.snappy) { ex.genre = g } } label: {
                    Text(g).font(.sf(15, .semibold)).foregroundStyle(ex.genre == g ? theme.onTint : theme.label)
                        .padding(.horizontal, 15).frame(height: 34)
                        .background(Capsule().fill(ex.genre == g ? theme.tint : theme.fill))
                }.buttonStyle(.press)
            }
        }
    }

    private var picks: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 12) {
                ForEach(ex.picks(), id: \.0.id) { item in
                    Button { router.push(.reader(item.0.id, "")) } label: { PickCard(post: item.0, why: item.1) }.buttonStyle(.press)
                }
            }
            .padding(.horizontal, 20).padding(.bottom, 14).padding(.top, 2)
        }
        .padding(.horizontal, -20)
    }

    @ViewBuilder private var searchResults: some View {
        let l = ex.order.compactMap { ex.posts[$0] }.filter {
            ($0.title + " " + $0.lines.joined(separator: " ") + " " + $0.n + " " + $0.tags + " " + $0.g).lowercased().contains(q.lowercased())
        }
        if l.isEmpty { Text("No poems match “\(q)”.").emptyStyle() }
        LazyVGrid(columns: [GridItem(.flexible(), spacing: 2), GridItem(.flexible(), spacing: 2)], spacing: 2) {
            ForEach(l) { p in Button { router.push(.post(p.id)) } label: { GridTile(post: p) }.buttonStyle(.plain) }
        }
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }
}

struct PickCard: View {
    let post: Post
    let why: String
    var body: some View {
        ZStack(alignment: .topLeading) {
            SceneImage(name: post.sceneImage)
            LinearGradient(colors: [.clear, .black.opacity(0.55)], startPoint: .center, endPoint: .bottom)
            Text(why).font(.sf(10, .semibold)).foregroundStyle(.white).lineLimit(1)
                .padding(.horizontal, 8).frame(height: 22)
                .background(Capsule().fill(.black.opacity(0.28))).overlay(Capsule().strokeBorder(.white.opacity(0.35), lineWidth: 0.5))
                .padding(10)
            VStack(alignment: .leading, spacing: 4) {
                Spacer()
                Text(post.title).font(.sf(16, .bold)).foregroundStyle(.white).lineLimit(1)
                Text(post.lines.first ?? "").font(.serifItalic(13)).foregroundStyle(.white.opacity(0.9)).lineLimit(2)
                HStack(spacing: 6) {
                    Avatar(key: post.i, size: 20)
                    Text("\(post.firstName) · \(post.loc)").font(.sf(11, .medium)).foregroundStyle(.white.opacity(0.9)).lineLimit(1)
                }.padding(.top, 6)
            }.padding(12)
        }
        .frame(width: 157, height: 216)
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .shadow(color: .black.opacity(0.18), radius: 10, y: 8)
    }
}

struct FeedPost: View {
    let post: Post
    @EnvironmentObject var ex: ExploreStore
    @EnvironmentObject var router: Router
    @Environment(\.theme) var theme
    @State private var comments = false
    @State private var burst = false

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            PostHeader(post: post)
            PoemCardFace(post: post, height: 440, burst: burst)
                .onTapGesture(count: 2) { like() }
                .onTapGesture { router.push(.reader(post.id, "")) }
            ActionBar(post: post, comments: $comments)
            Caption(post: post)
        }
        .sheet(isPresented: $comments) { CommentsSheet(postID: post.id).presentationDetents([.medium, .large]).presentationCornerRadius(28) }
    }
    private func like() {
        if !ex.liked.contains(post.id) { ex.toggleLike(post.id) }
        withAnimation(.spring(response: 0.3, dampingFraction: 0.5)) { burst = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.7) { withAnimation { burst = false } }
    }
}

struct PostHeader: View {
    let post: Post
    @EnvironmentObject var ex: ExploreStore
    @EnvironmentObject var router: Router
    @EnvironmentObject var toaster: Toaster
    @Environment(\.theme) var theme
    var body: some View {
        HStack(spacing: 10) {
            Button { router.push(.profile(post.i)) } label: { Avatar(key: post.i, size: 34) }
            VStack(alignment: .leading, spacing: 1) {
                HStack(spacing: 6) {
                    Button { router.push(.profile(post.i)) } label: { Text(post.n).font(.sf(15, .semibold)).foregroundStyle(theme.label) }
                    if post.i != "me" {
                        Button { ex.toggleFollow(post.i) } label: {
                            Text(ex.following.contains(post.i) ? "Following" : "Follow").font(.sf(13, .medium))
                                .foregroundStyle(ex.following.contains(post.i) ? theme.label2 : theme.tint)
                        }
                    }
                }
                HStack(spacing: 3) {
                    Image(systemName: "mappin").font(.system(size: 10))
                    Text("\(post.loc) · \(post.time.lowercased())").font(.sf(12))
                }.foregroundStyle(theme.label2)
            }
            Spacer()
            Menu {
                Button { UIPasteboard.general.string = "https://mypoetry.app/p/\(post.id)"; toaster.show("Link copied") } label: { Label("Copy link", systemImage: "link") }
                Button { toaster.show("You won’t see \(post.firstName) for a while") } label: { Label("Mute \(post.n)", systemImage: "speaker.slash") }
                Button { toaster.show("We’ll show fewer like this") } label: { Label("Not interested", systemImage: "eye.slash") }
                Button(role: .destructive) { toaster.show("Thanks. We’ll take a look.") } label: { Label("Report poem", systemImage: "exclamationmark.bubble") }
            } label: { Image(systemName: "ellipsis").font(.system(size: 17, weight: .bold)).foregroundStyle(theme.label).frame(width: 34, height: 34) }
        }
    }
}

struct PoemCardFace: View {
    let post: Post
    var height: CGFloat = 440
    var burst = false
    var showBadge = true
    @ObservedObject private var voice = PoemVoice.shared
    var body: some View {
        let on = voice.playing == post.id
        ZStack {
            SceneImage(name: post.sceneImage)
            LinearGradient(colors: [.black.opacity(0.15), .black.opacity(0.35), .black.opacity(0.45)], startPoint: .top, endPoint: .bottom)
            VStack(spacing: 16) {
                Text(post.title.uppercased()).font(.sf(12, .medium)).tracking(2.6).foregroundStyle(.white.opacity(0.9))
                VStack(spacing: 2) {
                    ForEach(Array(post.lines.enumerated()), id: \.offset) { _, l in
                        if l.isEmpty { Spacer().frame(height: 12) }
                        else { Text(l).font(.serifItalic(20)).foregroundStyle(.white).multilineTextAlignment(.center).shadow(color: .black.opacity(0.35), radius: 6, y: 1) }
                    }
                }
            }
            .padding(.horizontal, 24).padding(.bottom, 40)
            VStack {
                HStack {
                    if post.pot == 1 { Text("✦ POEM OF THE DAY").font(.sf(10, .bold)).tracking(1).foregroundStyle(.white).padding(.horizontal, 10).frame(height: 24).background(Capsule().fill(.white.opacity(0.2))) }
                    Spacer()
                    if showBadge { Text(post.g).font(.sf(11, .semibold)).foregroundStyle(.white).padding(.horizontal, 10).frame(height: 24).background(Capsule().fill(.black.opacity(0.3))).overlay(Capsule().strokeBorder(.white.opacity(0.4), lineWidth: 0.5)) }
                }
                Spacer()
                HStack {
                    Button { PoemVoice.shared.toggle(post) } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "music.note").font(.system(size: 11))
                            Text("\(post.n) · Original audio").font(.sf(12, .medium)).lineLimit(1)
                            EqBars(on: on)
                        }
                        .foregroundStyle(.white).padding(.horizontal, 12).frame(height: 32)
                        .background(Capsule().fill(.black.opacity(0.35)))
                    }
                    Spacer()
                    Button { PoemVoice.shared.toggle(post) } label: {
                        Image(systemName: on ? "speaker.wave.2.fill" : "speaker.slash.fill").font(.system(size: 13)).foregroundStyle(.white)
                            .frame(width: 32, height: 32).background(Circle().fill(.black.opacity(0.35)))
                    }
                }
            }.padding(14)
            if burst {
                Image(systemName: "heart.fill").font(.system(size: 90)).foregroundStyle(.white).shadow(radius: 10)
                    .transition(.scale.combined(with: .opacity))
            }
        }
        .frame(height: height)
        .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
        .contentShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
    }
}

struct EqBars: View {
    let on: Bool
    var body: some View {
        TimelineView(.animation(minimumInterval: 0.12, paused: !on)) { tl in
            let t = tl.date.timeIntervalSinceReferenceDate
            HStack(alignment: .bottom, spacing: 2) {
                ForEach(0..<3, id: \.self) { i in
                    Capsule().fill(.white).frame(width: 2.5, height: on ? CGFloat(4 + abs(sin(t * 6 + Double(i) * 1.3)) * 8) : 3)
                }
            }.frame(height: 12)
        }
    }
}

struct ActionBar: View {
    let post: Post
    @Binding var comments: Bool
    @State private var share = false
    @EnvironmentObject var ex: ExploreStore
    @Environment(\.theme) var theme
    var body: some View {
        let liked = ex.liked.contains(post.id)
        HStack(spacing: 18) {
            Button { ex.toggleLike(post.id) } label: {
                HStack(spacing: 6) {
                    Image(systemName: liked ? "heart.fill" : "heart").font(.system(size: 23)).foregroundStyle(liked ? Color(hex: "#E0245E") : theme.label)
                        .symbolEffect(.bounce, value: liked)
                    Text(ExploreStore.grouped(ex.likes(post))).font(.sf(15, .medium)).foregroundStyle(theme.label)
                }
            }
            Button { comments = true } label: {
                HStack(spacing: 6) { Image(systemName: "bubble.right").font(.system(size: 22)); Text("\(post.cm + ex.addedComments[post.id, default: 0])").font(.sf(15, .medium)) }
                    .foregroundStyle(theme.label)
            }
            Button { share = true } label: {
                Image(systemName: "square.and.arrow.up").font(.system(size: 21)).foregroundStyle(theme.label)
            }
            .accessibilityLabel("Share")
            Spacer()
            Button { ex.toggleSave(post.id) } label: {
                Image(systemName: ex.isSaved(post.id) ? "bookmark.fill" : "bookmark").font(.system(size: 22)).foregroundStyle(theme.label)
            }
        }
        .buttonStyle(.plain)
        .sheet(isPresented: $share) { PoemShareSheet(post: post) }
    }
}

struct Caption: View {
    let post: Post
    @Environment(\.theme) var theme
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            (Text(post.n).font(.sf(14, .semibold)) + Text(" " + post.cap + " ").font(.sf(14)) + Text(post.tags).font(.sf(14)).foregroundColor(theme.tint))
                .foregroundStyle(theme.label)
            Text(post.time).font(.sf(11, .medium)).tracking(0.6).foregroundStyle(theme.label2)
        }
    }
}

struct CommentsSheet: View {
    let postID: String
    @EnvironmentObject var ex: ExploreStore
    @Environment(\.theme) var theme
    @Environment(\.dismiss) var dismiss
    @State private var text = ""
    @State private var likedC: Set<UUID> = []
    var body: some View {
        let p = ex.posts[postID]
        VStack(spacing: 0) {
            SheetGrab()
            HStack {
                Text("Comments").font(.sf(17, .semibold)); Text("\(p?.cms.count ?? 0)").font(.sf(14)).foregroundStyle(theme.label2)
                Spacer(); CircleButton(system: "xmark", size: 30, iconSize: 12) { dismiss() }
            }.padding(.horizontal, 20).padding(.vertical, 12)
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    ForEach(p?.cms ?? []) { c in
                        HStack(alignment: .top, spacing: 10) {
                            Avatar(key: c.i, size: 38)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(c.n).font(.sf(13, .semibold))
                                Text(c.t).font(.sf(15))
                                Text(c.ago).font(.sf(12)).foregroundStyle(theme.label2)
                            }
                            Spacer()
                            Button { if likedC.contains(c.id) { likedC.remove(c.id) } else { likedC.insert(c.id) } } label: {
                                VStack(spacing: 1) {
                                    Image(systemName: likedC.contains(c.id) ? "heart.fill" : "heart").font(.system(size: 15)).foregroundStyle(likedC.contains(c.id) ? Color(hex: "#E0245E") : theme.label2)
                                    Text("\(c.likes + (likedC.contains(c.id) ? 1 : 0))").font(.sf(11)).foregroundStyle(theme.label2)
                                }
                            }
                        }
                    }
                }.padding(.horizontal, 20)
            }
            HStack(spacing: 10) {
                Avatar(key: "A", size: 36)
                TextField("Add a comment…", text: $text).submitLabel(.send).onSubmit(send)
                    .padding(.horizontal, 14).frame(height: 40).background(Capsule().fill(theme.fill))
                Button("Post", action: send).font(.sf(15, .semibold)).foregroundStyle(text.isEmpty ? theme.label2 : theme.tint).disabled(text.isEmpty)
            }.padding(.horizontal, 16).padding(.vertical, 10)
        }
        .background(theme.card)
    }
    private func send() { ex.addComment(postID, text); text = "" }
}
struct GridTile: View {
    let post: Post
    @EnvironmentObject var ex: ExploreStore
    var body: some View {
        ZStack(alignment: .topLeading) {
            SceneImage(name: post.sceneImage)
            LinearGradient(colors: [.black.opacity(0.25), .black.opacity(0.4)], startPoint: .top, endPoint: .bottom)
            VStack(alignment: .leading, spacing: 6) {
                Text(post.title.uppercased()).font(.sf(10, .medium)).tracking(1.6).foregroundStyle(.white.opacity(0.9))
                Text(post.lines.filter { !$0.isEmpty }.prefix(4).joined(separator: " ")).font(.serifItalic(15)).foregroundStyle(.white).lineSpacing(2)
                    .multilineTextAlignment(.leading)
                Spacer(minLength: 0)
                HStack(spacing: 3) { Image(systemName: "heart.fill").font(.system(size: 9)); Text(ExploreStore.short(ex.likes(post))).font(.sf(11, .semibold)) }
                    .foregroundStyle(.white)
            }.padding(12)
        }
        .frame(height: 250)
        .clipped()
    }
}
