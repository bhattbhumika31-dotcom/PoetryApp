import SwiftUI
import PhotosUI
import AVFoundation

struct InstantCaptureSheet: View {
    let request: InstantRequest
    @EnvironmentObject var store: Store
    @EnvironmentObject var toaster: Toaster
    @Environment(\.theme) var theme
    @Environment(\.dismiss) var dismiss
    @State private var blocks: [InstantBlock] = [InstantBlock(t: "text", v: "")]
    @State private var pickerItem: PhotosPickerItem?
    @StateObject private var rec = VoiceRecorder()
    @State private var player: AVAudioPlayer?
    @FocusState private var focused: UUID?

    private var hasContent: Bool { blocks.contains { $0.t != "text" || !$0.v.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty } }

    var body: some View {
        VStack(spacing: 0) {
            SheetGrab()
            ZStack {
                Text("Instant").font(.sf(17, .semibold)).foregroundStyle(.black)
                HStack {
                    CircleButton(system: "xmark", size: 34, iconSize: 13) { dismiss() }
                    Spacer()
                    Button { save() } label: {
                        Image(systemName: "checkmark").font(.system(size: 14, weight: .heavy))
                            .foregroundStyle(hasContent ? theme.onTint : Color(hex: "#C7C7CC"))
                            .frame(width: 34, height: 34)
                            .background(Circle().fill(hasContent ? theme.tint : Color(hex: "#F2F2F7")))
                    }.disabled(!hasContent)
                }
            }
            .padding(.horizontal, 16).padding(.top, 10).padding(.bottom, 8)

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 14) {
                    HStack(spacing: 8) {
                        Circle().fill(Color(hex: "#F2B23E")).frame(width: 6, height: 6)
                            .background(Circle().fill(Color(hex: "#F2B23E").opacity(0.18)).frame(width: 12, height: 12))
                        Text(TimeText.instantDate()).font(.sf(13, .medium)).tracking(0.1).foregroundStyle(Color(hex: "#8E8E93"))
                    }
                    .padding(.leading, 2)
                    ForEach($blocks) { $b in blockView($b) }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 18).padding(.top, 6).padding(.bottom, 60)
            }

            HStack(spacing: 14) {
                PhotosPicker(selection: $pickerItem, matching: .images) {
                    Image(systemName: "photo.on.rectangle.angled").font(.system(size: 20)).foregroundStyle(Color(hex: "#1C1C1E"))
                        .frame(width: 46, height: 46).background(Circle().fill(theme.fill))
                }
                .buttonStyle(PressStyle(scale: 0.9))
                .accessibilityLabel("Attach photo from library")
                Button { toggleRecord() } label: {
                    HStack(spacing: 8) {
                        Image(systemName: rec.recording ? "stop.fill" : "mic").font(.system(size: 19)).foregroundStyle(rec.recording ? .white : Color(hex: "#1C1C1E"))
                        if rec.recording { Text(String(format: "%d:%02d", Int(rec.elapsed) / 60, Int(rec.elapsed) % 60)).font(.sf(15, .semibold).monospacedDigit()).foregroundStyle(.white) }
                    }
                    .padding(.horizontal, rec.recording ? 16 : 0)
                    .frame(minWidth: 46, minHeight: 46)
                    .background(Capsule().fill(rec.recording ? AnyShapeStyle(LinearGradient(colors: [Color(hex: "#F2B23E"), Color(hex: "#E8892A")], startPoint: .topLeading, endPoint: .bottomTrailing)) : AnyShapeStyle(theme.fill)))
                }
                .buttonStyle(PressStyle(scale: 0.9))
                .accessibilityLabel(rec.recording ? "Stop recording" : "Record a voice note")
                Spacer()
            }
            .padding(.horizontal, 18).padding(.top, 10).padding(.bottom, 10)
            .background(.ultraThinMaterial)
            .background(Color.white.opacity(0.72))
            .overlay(alignment: .top) { Rectangle().fill(Color(hex: "#3C3C43").opacity(0.18)).frame(height: 0.5) }
        }
        .background {
            GeometryReader { g in
                ZStack {
                    Color.white
                    VStack(spacing: 0) {
                        EllipticalGradient(colors: [Color(hex: "#F2B23E").opacity(0.18), .clear], center: .top, startRadiusFraction: 0, endRadiusFraction: 0.7)
                            .frame(width: g.size.width * 1.2, height: g.size.height * 0.42)
                        Spacer(minLength: 0)
                    }
                    Image("instant_feathers").resizable().scaledToFill()
                        .frame(width: g.size.width, height: g.size.height)
                        .opacity(0.9)
                }
                .frame(width: g.size.width, height: g.size.height)
                .clipped()
            }
            .ignoresSafeArea()
            .allowsHitTesting(false)
        }
        .onAppear(perform: load)
        .onChange(of: pickerItem) { _, item in
            Task {
                if let d = try? await item?.loadTransferable(type: Data.self), let ui = UIImage(data: d), let name = MediaStore.save(ui) {
                    blocks.append(InstantBlock(t: "photo", v: name, file: name))
                    blocks.append(InstantBlock(t: "text", v: ""))
                }
                pickerItem = nil
            }
        }
    }

    @ViewBuilder private func blockView(_ b: Binding<InstantBlock>) -> some View {
        switch b.wrappedValue.t {
        case "photo":
            StoredImage(name: b.wrappedValue.file ?? b.wrappedValue.v)
                .frame(height: 200).frame(maxWidth: .infinity)
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                .overlay(alignment: .topTrailing) {
                    Button { blocks.removeAll { $0.id == b.wrappedValue.id } } label: {
                        Image(systemName: "xmark").font(.system(size: 11, weight: .bold)).foregroundStyle(.white)
                            .frame(width: 26, height: 26).background(Circle().fill(.black.opacity(0.45)))
                    }.padding(8)
                }
        case "voice":
            Button { play(b.wrappedValue) } label: {
                HStack(spacing: 10) {
                    Image(systemName: "play.fill").font(.system(size: 11)).foregroundStyle(.white).frame(width: 28, height: 28).background(Circle().fill(Palette.instantOrange))
                    WaveBars().frame(height: 22)
                    Text(String(format: "%d:%02d", Int(b.wrappedValue.sec) / 60, Int(b.wrappedValue.sec) % 60)).font(.sf(13, .medium)).foregroundStyle(theme.label)
                }
                .padding(10).background(RoundedRectangle(cornerRadius: 14).fill(theme.fill.opacity(0.8)))
            }.buttonStyle(.plain)
        default:
            HStack(alignment: .top, spacing: 8) {
                GripDots().padding(.top, 9)
                TextField("Start writing…", text: b.v, axis: .vertical)
                    .font(.serifItalic(19)).foregroundStyle(Palette.brown).tint(Color(hex: "#E8892A"))
                    .focused($focused, equals: b.wrappedValue.id)
            }
        }
    }

    private func load() {
        if let id = request.poemID, let p = store.poem(id) {
            blocks = p.blocks.isEmpty ? [InstantBlock(t: "text", v: p.lines)] : p.blocks
            if blocks.last?.t != "text" { blocks.append(InstantBlock(t: "text", v: "")) }
        } else {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { focused = blocks.first?.id }
        }
    }

    private func toggleRecord() {
        if rec.recording {
            if let r = rec.stop() { blocks.append(InstantBlock(t: "voice", v: "", sec: r.1, file: r.0)); blocks.append(InstantBlock(t: "text", v: "")) }
        } else { rec.start() }
    }
    private func play(_ b: InstantBlock) {
        guard let f = b.file else { toaster.show("Voice note"); return }
        try? AVAudioSession.sharedInstance().setCategory(.playback)
        player = try? AVAudioPlayer(contentsOf: MediaStore.url(f)); player?.play()
    }

    private func save() {
        if rec.recording { toggleRecord() }
        let clean = blocks.filter { $0.t != "text" || !$0.v.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
        guard !clean.isEmpty else { dismiss(); return }
        let first = clean.first { $0.t == "text" }?.v.components(separatedBy: "\n").first ?? "Photo or sketch"
        let title = String(first.prefix(28))
        if let id = request.poemID { store.updateInstant(id, title: store.poem(id)?.title ?? title, blocks: clean) }
        else { store.addInstant(title: title, blocks: clean) }
        Haptic.success(); toaster.show("Saved to Instants"); dismiss()
    }
}

struct GripDots: View {
    var body: some View {
        VStack(spacing: 3) {
            ForEach(0..<3, id: \.self) { _ in
                HStack(spacing: 3) { Circle().frame(width: 3.2, height: 3.2); Circle().frame(width: 3.2, height: 3.2) }
            }
        }
        .foregroundStyle(Color(hex: "#C7C7CC"))
    }
}

struct WaveBars: View {
    var body: some View {
        HStack(spacing: 2) {
            ForEach(0..<22, id: \.self) { i in
                Capsule().fill(Palette.instantOrange.opacity(0.7))
                    .frame(width: 2.5, height: CGFloat(6 + abs(sin(Double(i) * 1.7) * 12 + cos(Double(i) * 0.6) * 4)))
            }
        }
    }
}

@MainActor
final class VoiceRecorder: ObservableObject {
    @Published var recording = false
    @Published var elapsed: TimeInterval = 0
    private var recorder: AVAudioRecorder?
    private var timer: Timer?
    private var file = ""

    func start() {
        AVAudioApplication.requestRecordPermission { ok in
            Task { @MainActor in
                guard ok else { return }
                do {
                    let s = AVAudioSession.sharedInstance()
                    try s.setCategory(.playAndRecord, mode: .default, options: [.defaultToSpeaker])
                    try s.setActive(true)
                    self.file = "voice_\(UUID().uuidString).m4a"
                    let r = try AVAudioRecorder(url: MediaStore.url(self.file), settings: [
                        AVFormatIDKey: Int(kAudioFormatMPEG4AAC), AVSampleRateKey: 44100, AVNumberOfChannelsKey: 1,
                        AVEncoderAudioQualityKey: AVAudioQuality.high.rawValue])
                    r.record(); self.recorder = r; self.recording = true; self.elapsed = 0
                    self.timer = Timer.scheduledTimer(withTimeInterval: 0.25, repeats: true) { _ in
                        Task { @MainActor in self.elapsed = self.recorder?.currentTime ?? self.elapsed }
                    }
                } catch { self.recording = false }
            }
        }
    }
    func stop() -> (String, Double)? {
        guard let r = recorder else { return nil }
        let sec = r.currentTime
        r.stop(); timer?.invalidate(); recorder = nil; recording = false
        return (file, sec)
    }
}
