import SwiftUI
import PhotosUI
import AVFoundation

struct NewPostView: View {
    let title: String
    let text: String
    let poemID: String?
    let scene: String
    let card: AnyView
    let onBack: () -> Void
    let onPosted: () -> Void

    @EnvironmentObject var store: Store
    @EnvironmentObject var explore: ExploreStore
    @EnvironmentObject var router: Router
    @EnvironmentObject var toaster: Toaster
    @Environment(\.theme) var theme

    @AppStorage("mpShowSig") private var showSig = true
    @AppStorage("mpWmText") private var wmText = ""
    @AppStorage("mpLogo") private var logo = ""

    @State private var caption = ""
    @State private var genres: [String] = []
    @State private var location = ""
    @State private var audience = "Everyone"
    @State private var comments = true
    @State private var alsoSave = false
    @State private var col = ""
    @State private var voiceFile: String?
    @State private var voiceSec: Double = 0
    @State private var includeVoice = true
    @State private var showRecorder = false
    @State private var showWatermark = false
    @State private var zoom = false
    @State private var posting = false
    @State private var player: AVAudioPlayer?
    @FocusState private var capFocus: Bool

    static let allGenres = ["Love", "Nature", "Emotion", "Memories", "Night", "Hope", "Rain", "Longing", "Friendship", "Home"]
    private let ink = Color(hex: "#2B211B")
    private let mute = Color(hex: "#8A7262")

    var body: some View {
        VStack(spacing: 0) {
            ZStack {
                Text("New post").font(.sf(19, .semibold)).foregroundStyle(ink)
                HStack {
                    Button { Haptic.tap(); onBack() } label: {
                        Image(systemName: "chevron.left").font(.system(size: 18, weight: .semibold)).foregroundStyle(theme.label)
                            .frame(width: 44, height: 44).background(Circle().fill(theme.fill))
                    }.accessibilityLabel("Back to card")
                    Spacer()
                    Button { post() } label: {
                        Text(posting ? "Posting…" : "Post").font(.sf(17, .semibold)).foregroundStyle(Color(hex: "#FFFDF9"))
                            .padding(.horizontal, 18).frame(height: 40).background(Capsule().fill(theme.tint))
                            .shadow(color: theme.tint.opacity(0.6), radius: 9, y: 8)
                    }.disabled(posting)
                }
            }
            .padding(.horizontal, 16).padding(.top, 6)

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 0) {
                    steps.frame(maxWidth: .infinity).padding(.top, 12)

                    HStack(alignment: .top, spacing: 14) {
                        Button { withAnimation { zoom = true } } label: {
                            card.frame(width: 92, height: 115)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Preview card full screen")
                        ZStack(alignment: .topLeading) {
                            if caption.isEmpty {
                                Text("Write a caption…").font(.sf(16)).foregroundStyle(Color(hex: "#B3A496")).padding(.top, 8).padding(.leading, 4)
                            }
                            TextEditor(text: Binding(get: { caption }, set: { caption = String($0.prefix(300)) }))
                                .font(.sf(16)).foregroundStyle(ink)
                                .scrollContentBackground(.hidden)
                                .focused($capFocus)
                            Text("\(caption.count)/300").font(.sf(12).monospacedDigit()).foregroundStyle(Color(hex: "#9A8778"))
                                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
                        }
                        .frame(height: 115)
                    }
                    .padding(.top, 18)

                    sectionLabel("Voice over", voiceFile == nil ? "None" : (includeVoice ? "On the post" : "Not on the post"))
                    group {
                        if let _ = voiceFile {
                            row {
                                icon("mic")
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("Your voice over").font(.sf(16)).foregroundStyle(ink)
                                    HStack(spacing: 8) {
                                        Text(String(format: "%d:%02d", Int(voiceSec) / 60, Int(voiceSec) % 60)).font(.sf(13)).foregroundStyle(mute)
                                        WaveBars().frame(height: 18)
                                    }
                                }
                                Spacer()
                                Button { play() } label: {
                                    Image(systemName: "play.fill").font(.system(size: 13)).foregroundStyle(.white)
                                        .frame(width: 32, height: 32).background(Circle().fill(theme.tint))
                                }
                            }
                            divider
                            row {
                                Toggle(isOn: $includeVoice) { Text("Include in post").font(.sf(16)).foregroundStyle(ink) }.tint(theme.tint)
                            }
                            divider
                            Button { showRecorder = true } label: {
                                row { Text("Record again").font(.sf(16)).foregroundStyle(theme.tint); Spacer(); chevron }
                            }.buttonStyle(.plain)
                            divider
                            Button { voiceFile = nil; toaster.show("Voice over removed") } label: {
                                row { Text("Remove voice over").font(.sf(16)).foregroundStyle(Color(hex: "#B3261E")); Spacer() }
                            }.buttonStyle(.plain)
                        } else {
                            Button { showRecorder = true } label: {
                                row {
                                    icon("mic")
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text("Record your voice").font(.sf(16)).foregroundStyle(ink)
                                        Text("Read your poem aloud from a big poem view").font(.sf(13)).foregroundStyle(mute).lineLimit(1).minimumScaleFactor(0.8)
                                    }
                                    Spacer(); chevron
                                }
                            }.buttonStyle(.plain)
                        }
                    }
                    hint("People hear your voice when they open the post, like audio on a reel.")
                    sectionLabel("Poet’s Note · on the card", nil)
                    group {
                        row {
                            icon("person")
                            Text("Author").font(.sf(16)).foregroundStyle(ink)
                            TextField("Your name", text: Binding(get: { store.author }, set: { store.author = String($0.prefix(40)) }))
                                .font(.sf(16)).foregroundStyle(ink).multilineTextAlignment(.trailing)
                        }
                        divider
                        Button { showWatermark = true } label: {
                            row {
                                icon("signature")
                                Text("Watermark / logo").font(.sf(16)).foregroundStyle(ink)
                                Spacer()
                                Text(wmText.isEmpty && logo.isEmpty ? "Add" : "Added").font(.sf(16)).foregroundStyle(wmText.isEmpty && logo.isEmpty ? Color(hex: "#B3A496") : theme.tint)
                                chevron
                            }
                        }.buttonStyle(.plain)
                        divider
                        row {
                            icon("eye")
                            Toggle(isOn: $showSig) { Text("Show watermark").font(.sf(16)).foregroundStyle(ink) }.tint(theme.tint)
                        }
                    }
                    hint("Changes here update your card straight away.")
                    sectionLabel("Genre", "Pick up to 3")
                    FlowLayout(spacing: 8, lineSpacing: 8) {
                        ForEach(Self.allGenres, id: \.self) { g in
                            let on = genres.contains(g)
                            Button {
                                if on { genres.removeAll { $0 == g } }
                                else if genres.count < 3 { genres.append(g) }
                                else { toaster.show("Pick up to 3") }
                            } label: {
                                Text(g).font(.sf(15, .medium)).foregroundStyle(on ? theme.onTint : ink)
                                    .padding(.horizontal, 14).frame(height: 34)
                                    .background(Capsule().fill(on ? theme.tint : theme.fill))
                            }.buttonStyle(.press)
                        }
                    }

                    group {
                        row {
                            icon("mappin")
                            Text("Location").font(.sf(16)).foregroundStyle(ink)
                            TextField("Add location", text: Binding(get: { location }, set: { location = String($0.prefix(40)) }))
                                .font(.sf(16)).foregroundStyle(ink).multilineTextAlignment(.trailing)
                        }
                    }
                    .padding(.top, 12)

                    sectionLabel("Who can see it", nil)
                    Segmented(items: ["Everyone", "Followers", "Only me"], selection: $audience, height: 40)

                    group {
                        row { Toggle(isOn: $comments) { Text("Allow comments").font(.sf(16)).foregroundStyle(ink) }.tint(theme.tint) }
                        divider
                        row { Toggle(isOn: Binding(get: { alsoSave }, set: { alsoSave = $0; if !$0 { col = "" } })) { Text("Also save to a collection").font(.sf(16)).foregroundStyle(ink) }.tint(theme.tint) }
                    }
                    .padding(.top, 10)

                    if alsoSave {
                        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 4), spacing: 14) {
                            ForEach(["Untitled"] + store.userCollections.filter { $0 != "Untitled" }, id: \.self) { c in
                                Button { col = col == c ? "" : c } label: {
                                    VStack(spacing: 7) {
                                        if c == "Untitled" {
                                            Image(systemName: "tray.and.arrow.down").font(.system(size: 22, weight: .medium)).foregroundStyle(.white)
                                                .frame(width: 62, height: 62)
                                                .background(RoundedRectangle(cornerRadius: 17, style: .continuous).fill(LinearGradient(colors: [Color(hex: "#C2AE9C"), Color(hex: "#8C7462")], startPoint: .top, endPoint: .bottom)))
                                        } else {
                                            HomeCollectionTile(collection: c)
                                        }
                                        Text(c).font(.sf(13, col == c ? .semibold : .medium)).foregroundStyle(col == c ? theme.tint : ink).lineLimit(1)
                                    }
                                    .overlay(alignment: .topTrailing) {
                                        if col == c { Image(systemName: "checkmark.circle.fill").font(.system(size: 20)).foregroundStyle(.white, theme.tint).offset(x: -2, y: -6) }
                                    }
                                }.buttonStyle(.press)
                            }
                        }
                        .padding(.top, 14)
                        .transition(.opacity)
                    }
                }
                .padding(.horizontal, 20).padding(.bottom, 60)
            }
            .scrollDismissesKeyboard(.interactively)
        }
        .background(Color.white.ignoresSafeArea())
        .animation(.snappy, value: alsoSave)
        .overlay {
            if zoom {
                ZStack {
                    Color.black.opacity(0.55).ignoresSafeArea()
                    card.frame(width: 330, height: 412)
                }
                .onTapGesture { withAnimation { zoom = false } }
                .transition(.opacity)
            }
        }
        .fullScreenCover(isPresented: $showRecorder) {
            VoiceOverRecorder(title: title, text: text, scene: scene) { file, sec in
                voiceFile = file; voiceSec = sec; includeVoice = true
            }
        }
        .sheet(isPresented: $showWatermark) {
            WatermarkSheet().presentationDetents([.medium]).presentationCornerRadius(28)
        }
    }

    private var steps: some View {
        HStack(spacing: 10) {
            Text("Card").foregroundStyle(ink)
            Rectangle().fill(Color(hex: "#D9CEC3")).frame(width: 34, height: 1.5)
            Text("Details").foregroundStyle(ink)
            Rectangle().fill(Color(hex: "#D9CEC3")).frame(width: 34, height: 1.5)
            Text("Post").foregroundStyle(Color(hex: "#B3A496"))
        }
        .font(.sf(15, .semibold))
    }
    private func sectionLabel(_ l: String, _ v: String?) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(l.uppercased()).font(.sf(12.5, .medium)).tracking(0.5).foregroundStyle(Color(hex: "#8E8279"))
            Spacer()
            if let v { Text(v).font(.sf(13)).foregroundStyle(Color(hex: "#8E8279")) }
        }
        .padding(.horizontal, 6).padding(.top, 24).padding(.bottom, 8)
    }
    private func hint(_ t: String) -> some View {
        Text(t).font(.sf(13)).foregroundStyle(Color(hex: "#8E8279")).padding(.horizontal, 6).padding(.top, 8)
    }
    private func group<V: View>(@ViewBuilder _ c: () -> V) -> some View {
        VStack(spacing: 0) { c() }
    }
    private func row<V: View>(@ViewBuilder _ c: () -> V) -> some View {
        HStack(spacing: 14) { c() }.padding(.horizontal, 6).frame(minHeight: 52).contentShape(Rectangle())
    }
    private var divider: some View { Rectangle().fill(Color(hex: "#3C3C43").opacity(0.12)).frame(height: 0.5).padding(.leading, 50) }
    private var chevron: some View { Image(systemName: "chevron.right").font(.system(size: 14, weight: .semibold)).foregroundStyle(Color(hex: "#C7C7CC")) }
    private func icon(_ s: String) -> some View {
        Image(systemName: s).font(.system(size: 15)).foregroundStyle(theme.tint)
            .frame(width: 30, height: 30).background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(theme.fill))
    }

    private func play() {
        guard let f = voiceFile else { return }
        try? AVAudioSession.sharedInstance().setCategory(.playback)
        player = try? AVAudioPlayer(contentsOf: MediaStore.url(f)); player?.play()
    }


    private func post() {
        if alsoSave && col.isEmpty { toaster.show("Pick a collection, or switch it off"); return }
        posting = true
        let r = store.commit(poemID: poemID, title: title, text: text)
        if let id = r?.poemID ?? poemID {
            if !col.isEmpty {
                if !store.collections.contains(col) { store.collections.append(col) }
                store.addToCollection(id, col)
            }
            store.setDone(id, true)
        }
        explore.addMyPost(title: title, text: text, scene: scene, genre: genres.first(where: { ExploreStore.genres.contains($0) }) ?? "Nature")
        Haptic.success()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.65) {
            posting = false
            onPosted()
            router.tab = 0
            router.homePath = NavigationPath()
            toaster.show("Posted ✓")
        }
    }
}

struct WatermarkSheet: View {
    @AppStorage("mpWmText") private var wmText = ""
    @AppStorage("mpLogo") private var logo = ""
    @Environment(\.theme) var theme
    @Environment(\.dismiss) var dismiss
    @State private var item: PhotosPickerItem?
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            SheetGrab().frame(maxWidth: .infinity)
            SheetNav(title: "Watermark / logo") { dismiss() }.padding(.horizontal, -16)
            Text("Add a text watermark, or a logo from your gallery.").font(.sf(14)).foregroundStyle(theme.label2)
            TextField("Text watermark, e.g. @yourname", text: Binding(get: { wmText }, set: { wmText = String($0.prefix(30)) }))
                .font(.sf(16)).padding(.horizontal, 14).frame(height: 46)
                .background(RoundedRectangle(cornerRadius: 12).fill(theme.fill))
            HStack(spacing: 12) {
                if !logo.isEmpty, let img = MediaStore.image(logo) {
                    Image(uiImage: img).resizable().scaledToFit().frame(height: 44)
                    Button("Remove") { logo = "" }.foregroundStyle(Color(hex: "#B3261E"))
                }
                Spacer()
                PhotosPicker(selection: $item, matching: .images) { Text(logo.isEmpty ? "Upload image" : "Change") }
                    .buttonStyle(TintedButton())
            }
            Spacer()
        }
        .padding(.horizontal, 20)
        .background(theme.card)
        .onChange(of: item) { _, it in
            Task { if let d = try? await it?.loadTransferable(type: Data.self), let ui = UIImage(data: d), let n = MediaStore.save(ui) { logo = n } }
        }
    }
}

struct VoiceOverRecorder: View {
    let title: String
    let text: String
    let scene: String
    let onUse: (String, Double) -> Void
    @Environment(\.dismiss) var dismiss
    @StateObject private var rec = VoiceRecorder()
    @State private var file: String?
    @State private var sec: Double = 0
    @State private var player: AVAudioPlayer?

    var body: some View {
        ZStack {
            SceneImage(name: scene).ignoresSafeArea().blur(radius: 2)
            Color.black.opacity(0.5).ignoresSafeArea()
            VStack(spacing: 0) {
                HStack {
                    Button("Cancel") { if rec.recording { _ = rec.stop() }; dismiss() }.foregroundStyle(.white)
                    Spacer()
                    Text("Voice over").font(.sf(17, .semibold)).foregroundStyle(.white)
                    Spacer()
                    Button("Use") { if let file { onUse(file, sec) }; dismiss() }
                        .font(.sf(17, .semibold)).foregroundStyle(file == nil ? .white.opacity(0.4) : .white).disabled(file == nil)
                }
                .padding(.horizontal, 20).padding(.top, 10)
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 18) {
                        Text(title.isEmpty ? "Untitled" : title).font(.serif(30, .bold))
                        Text(text).font(.serifItalic(24)).lineSpacing(12)
                    }
                    .foregroundStyle(.white).frame(maxWidth: .infinity, alignment: .leading)
                    .padding(28)
                }
                Text(rec.recording ? "Recording… tap the red button when you finish" : (file == nil ? "Tap the red button and read your poem aloud" : "Listen back, record again, or tap Use"))
                    .font(.sf(14)).foregroundStyle(.white.opacity(0.8)).padding(.bottom, 8)
                Text(String(format: "%d:%02d", Int(rec.recording ? rec.elapsed : sec) / 60, Int(rec.recording ? rec.elapsed : sec) % 60))
                    .font(.sf(17, .semibold).monospacedDigit()).foregroundStyle(.white)
                HStack(spacing: 40) {
                    Button { play() } label: {
                        Image(systemName: "play.fill").font(.system(size: 20)).foregroundStyle(.white)
                            .frame(width: 54, height: 54).background(Circle().fill(.white.opacity(0.18)))
                    }.disabled(file == nil || rec.recording).opacity(file == nil ? 0.4 : 1)
                    Button {
                        if rec.recording { if let r = rec.stop() { file = r.0; sec = r.1 } }
                        else { player?.stop(); rec.start() }
                    } label: {
                        ZStack {
                            Circle().strokeBorder(.white, lineWidth: 4).frame(width: 78, height: 78)
                            RoundedRectangle(cornerRadius: rec.recording ? 8 : 31).fill(Color(hex: "#FF3B30"))
                                .frame(width: rec.recording ? 30 : 62, height: rec.recording ? 30 : 62)
                        }
                        .animation(.spring(response: 0.3), value: rec.recording)
                    }
                    .accessibilityLabel(rec.recording ? "Finish recording" : "Start recording")
                    Button { file = nil; sec = 0 } label: {
                        Image(systemName: "arrow.counterclockwise").font(.system(size: 20)).foregroundStyle(.white)
                            .frame(width: 54, height: 54).background(Circle().fill(.white.opacity(0.18)))
                    }.disabled(file == nil || rec.recording).opacity(file == nil ? 0.4 : 1)
                }
                .padding(.top, 14).padding(.bottom, 30)
            }
        }
    }
    private func play() {
        guard let f = file else { return }
        try? AVAudioSession.sharedInstance().setCategory(.playback)
        player = try? AVAudioPlayer(contentsOf: MediaStore.url(f)); player?.play()
    }
}
