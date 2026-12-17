import SwiftUI
import PhotosUI

struct CreateCardView: View {
    let title: String
    let text: String
    let poemID: String?
    let onBack: () -> Void
    let onPosted: () -> Void

    @EnvironmentObject var store: Store
    @EnvironmentObject var explore: ExploreStore
    @EnvironmentObject var toaster: Toaster
    @Environment(\.theme) var theme

    @State private var templates: [CardTemplate] = Bundled.load("templates", as: [CardTemplate].self) ?? []
    @State private var tpl = 0
    @State private var tab = "Templates"
    @State private var photo: UIImage?
    @State private var pickerItem: PhotosPickerItem?
    @State private var aiSeed: Int?
    @State private var style = CardStyle.load()
    @State private var target = "Title"
    @State private var customColor = Color.white
    @State private var showPost = false
    @State private var rendered: UIImage?
    @State private var saveTo = false
    @State private var zoom = false
    @State private var aiArt: String?
    @State private var aiFg = "#FFFFFF"
    @State private var showPlayground = false
    @State private var showShare = false

    static let colors = ["#FFFFFF", "#F6E7D2", "#E9B872", "#F2A07B", "#E58FA0", "#A9C9E8", "#9FC3A4", "#76513E", "#2B2320", "#1C1C1E"]
    static let sizeRange: [String: ClosedRange<Double>] = ["Title": 16...44, "Poem": 12...28]
    static let lhRange: [String: ClosedRange<Double>] = ["Title": 0.9...1.8, "Poem": 1.0...2.4]

    private var cur: CardTextStyle {
        get { target == "Title" ? style.title : style.body }
    }
    private func edit(_ f: (inout CardTextStyle) -> Void) {
        if target == "Title" { f(&style.title) } else { f(&style.body) }
        style.save()
    }

    var body: some View {
        VStack(spacing: 0) {
            header
            Button { zoom = true } label: { card.frame(width: 240, height: 300) }
                .buttonStyle(.plain)
                .padding(.top, 14).padding(.bottom, 16)
            tabs.padding(.horizontal, 20)
            ScrollView(showsIndicators: false) {
                if tab == "Templates" { templateGrid } else { textPanel }
            }
            .padding(.top, 14)
        }
        .background(Color.white.ignoresSafeArea())
        .onAppear(perform: render)
        .onChange(of: tpl) { _, _ in render() }
        .onChange(of: style) { _, _ in render() }
        .onChange(of: pickerItem) { _, item in
            Task {
                if let d = try? await item?.loadTransferable(type: Data.self), let ui = UIImage(data: d) { photo = ui; aiSeed = nil; aiArt = nil; render() }
            }
        }
        .sheet(isPresented: $showShare) {
            CardShareSheet(title: title, text: text, image: rendered,
                           onAddToCollection: { saveTo = true },
                           onPost: { showPost = true })
        }
        .overlay {
            if showPlayground {
                ImagePlaygroundView(poemText: title + " " + text,
                                    onCancel: { showPlayground = false },
                                    onDone: { img, fg, _ in
                                        aiArt = img; aiFg = fg; photo = nil; aiSeed = nil
                                        showPlayground = false; render(); toaster.show("Background added")
                                    })
                .zIndex(10)
            }
        }
        .sheet(isPresented: $saveTo) {
            CardSaveSheet(title: title, text: text)
                .presentationDetents([.fraction(0.75), .large]).presentationCornerRadius(28)
        }
        .overlay {
            if showPost {
                NewPostView(title: title, text: text, poemID: poemID, scene: currentScene, card: AnyView(card),
                            onBack: { showPost = false }, onPosted: { showPost = false; onPosted() })
            }
        }
        .overlay {
            if zoom {
                ZStack {
                    Color.black.opacity(0.55).ignoresSafeArea().onTapGesture { withAnimation { zoom = false } }
                    card.frame(width: 330, height: 412).onTapGesture { withAnimation { zoom = false } }
                }
                .transition(.opacity)
            }
        }
    }

    private var header: some View {
        HStack(spacing: 10) {
            Button { Haptic.tap(); onBack() } label: {
                Image(systemName: "chevron.left").font(.system(size: 18, weight: .semibold)).foregroundStyle(theme.label)
                    .frame(width: 44, height: 44).background(Circle().fill(theme.fill))
                    .shadow(color: Color(hex: "#342820").opacity(0.12), radius: 4, y: 2)
            }.accessibilityLabel("Back")
            Text("Create card").font(.sf(19, .semibold)).foregroundStyle(theme.label)
                .lineLimit(1).fixedSize().padding(.leading, 2)
            Spacer(minLength: 4)
            HStack(spacing: 0) {
                Button { saveTo = true } label: {
                    Image("icon_folder").renderingMode(.template).resizable().frame(width: 21, height: 21).frame(width: 40, height: 44)
                }.accessibilityLabel("Save to collection")
                Button { render(); showShare = true } label: {
                    Image(systemName: "square.and.arrow.up").font(.system(size: 18)).frame(width: 40, height: 44)
                }.accessibilityLabel("Share")
            }
            .foregroundStyle(theme.label)
            .padding(.horizontal, 4)
            .background(Capsule().fill(Color(hex: "#FBF8F3")))
            .overlay(Capsule().strokeBorder(Color(hex: "#342820").opacity(0.06)))
            .shadow(color: Color(hex: "#342820").opacity(0.08), radius: 6, y: 3)
            Button { showPost = true } label: {
                Text("Post").font(.sf(17, .semibold)).foregroundStyle(Color(hex: "#FFFDF9")).fixedSize()
                    .padding(.horizontal, 16).frame(height: 44).background(Capsule().fill(theme.tint))
                    .shadow(color: theme.tint.opacity(0.6), radius: 9, y: 8)
            }
        }
        .padding(.horizontal, 16).padding(.top, 6)
    }

    private var currentTemplate: CardTemplate? { templates.indices.contains(tpl) ? templates[tpl] : nil }
    private var currentScene: String { currentTemplate?.scene.map { "scene_\($0)" } ?? "scene_dusk" }
    private var card: some View {
        CardFace(title: title, text: text, template: currentTemplate, photo: photo, aiSeed: aiSeed, style: style, author: store.author, aiArt: aiArt, aiFg: aiFg)
    }

    @MainActor private func render() {
        let r = ImageRenderer(content: card.frame(width: 360, height: 450).environment(\.theme, theme))
        r.scale = 3
        rendered = r.uiImage
    }

    private var tabs: some View {
        HStack(spacing: 4) {
            tabButton("Templates", icon: "square.grid.2x2")
            tabButton("Text", icon: "textformat")
        }
        .padding(4)
        .background(Capsule().fill(theme.fill))
        .overlay(Capsule().strokeBorder(theme.tint.opacity(0.08)))
    }
    private func tabButton(_ t: String, icon: String) -> some View {
        let on = tab == t
        return Button { withAnimation(.snappy) { tab = t } } label: {
            HStack(spacing: 6) {
                Image(systemName: icon).font(.system(size: 14, weight: .semibold))
                Text(t).font(.sf(15, .semibold))
            }
            .foregroundStyle(on ? Color(hex: "#2B211B") : theme.tint)
            .frame(maxWidth: .infinity).frame(height: 40)
            .background(Capsule().fill(on ? Color.white : .clear).shadow(color: .black.opacity(on ? 0.08 : 0), radius: 5, y: 3))
        }.buttonStyle(.plain)
    }

    private var templateGrid: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 4), spacing: 6) {
            PhotosPicker(selection: $pickerItem, matching: .images) { toolTile("photo.on.rectangle.angled", "Gallery", ai: false) }
            Button { showPlayground = true } label: { toolTile("sparkle", "AI Create", ai: true) }
            ForEach(templates.indices, id: \.self) { i in
                let on = tpl == i && photo == nil && aiSeed == nil && aiArt == nil
                Button { photo = nil; aiSeed = nil; aiArt = nil; tpl = i } label: {
                    Color.clear
                        .aspectRatio(1, contentMode: .fit)
                        .overlay(TemplateSwatch(t: templates[i]))
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .shadow(color: .black.opacity(0.25), radius: 5, y: 5)
                        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(on ? theme.tint : .clear, lineWidth: 2.5).padding(-4))
                }
                .accessibilityLabel(templates[i].n)
            }
        }
        .padding(.horizontal, 20).padding(.top, 4).padding(.bottom, 40)
    }

    private func toolTile(_ s: String, _ l: String, ai: Bool) -> some View {
        Color.clear
            .aspectRatio(1, contentMode: .fit)
            .overlay {
                VStack(spacing: 8) {
                    if ai {
                        ZStack {
                            RoundedRectangle(cornerRadius: 7, style: .continuous)
                                .strokeBorder(LinearGradient(colors: [Color(hex: "#FF7A59"), Color(hex: "#F0589A"), Color(hex: "#9B72F2"), Color(hex: "#4C8DFF")], startPoint: .bottomLeading, endPoint: .topTrailing), lineWidth: 1.8)
                            Image(systemName: "sparkle").font(.system(size: 11, weight: .bold))
                                .foregroundStyle(LinearGradient(colors: [Color(hex: "#F0589A"), Color(hex: "#9B72F2")], startPoint: .bottomLeading, endPoint: .topTrailing))
                        }
                        .frame(width: 24, height: 24)
                    } else {
                        Image(systemName: s).font(.system(size: 22)).foregroundStyle(Color(hex: "#5A4537"))
                    }
                    Text(l).font(.sf(13, .semibold)).foregroundStyle(Color(hex: "#5A4537")).lineLimit(1).minimumScaleFactor(0.8)
                }
            }
            .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(theme.fill))
            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(Color(hex: "#342820").opacity(0.07)))
    }

    private var textPanel: some View {
        let o = cur
        let sizeR = Self.sizeRange[target]!, lhR = Self.lhRange[target]!
        let hindi = (title + text).unicodeScalars.contains { (0x0900...0x097F).contains($0.value) }
        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Text style").font(.sf(15, .semibold)).foregroundStyle(Color(hex: "#2B211B"))
                Spacer()
                miniSeg(["Title", "Poem"], selection: target) { target = $0 }.frame(width: 156)
            }
            .padding(.top, 6)

            label("Font", CardFonts.spec(o.f).name)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(CardFonts.all) { f in
                        let on = f.id == o.f
                        Button { edit { $0.f = f.id } } label: {
                            VStack(spacing: 5) {
                                ZStack(alignment: .topTrailing) {
                                    Text(f.deva || hindi ? "अ" : "Aa")
                                        .font(CardFonts.font(f.id, size: 23, bold: f.id == "sf", italic: false))
                                        .foregroundStyle(Color(hex: "#342820"))
                                        .frame(width: 64, height: 52)
                                    if f.deva { Text("हिं").font(.sf(9, .semibold)).foregroundStyle(Color(hex: "#8A7262")).padding(.top, 3).padding(.trailing, 5) }
                                }
                                .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(theme.fill))
                                .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(on ? theme.tint : .clear, lineWidth: 2))
                                Text(f.name).font(.sf(11, on ? .semibold : .medium)).foregroundStyle(on ? theme.tint : Color(hex: "#5A4537")).lineLimit(1)
                            }
                            .frame(width: 64)
                        }.buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 20).padding(.vertical, 2)
            }
            .padding(.horizontal, -20)
            if hindi { Text("हिन्दी कविता के लिए “हिं” वाले फ़ॉन्ट सबसे अच्छे दिखेंगे।").font(.sf(12)).foregroundStyle(Color(hex: "#8A7262")) }

            label("Size", "\(Int(o.s)) pt")
            HStack(spacing: 12) {
                Text("A").font(.sf(14, .semibold)).foregroundStyle(Color(hex: "#342820"))
                CardSlider(value: Binding(get: { o.s }, set: { v in edit { $0.s = v.rounded() } }), range: sizeR, step: 1)
                Text("A").font(.sf(24, .semibold)).foregroundStyle(Color(hex: "#342820"))
                HStack(spacing: 0) {
                    stepButton("−", disabled: o.s <= sizeR.lowerBound) { edit { $0.s = max(sizeR.lowerBound, $0.s - 1) } }
                    Rectangle().fill(theme.tint.opacity(0.3)).frame(width: 1, height: 18)
                    stepButton("+", disabled: o.s >= sizeR.upperBound) { edit { $0.s = min(sizeR.upperBound, $0.s + 1) } }
                }
                .background(RoundedRectangle(cornerRadius: 8).fill(theme.tint.opacity(0.1)))
            }

            HStack {
                HStack(spacing: 8) {
                    toggleBox("B", on: o.b, italic: false) { edit { $0.b.toggle() } }
                    toggleBox("I", on: o.i, italic: true) { edit { $0.i.toggle() } }
                }
                Spacer()
                HStack(spacing: 0) {
                    ForEach(["left", "center", "right", "justify"], id: \.self) { a in
                        Button { edit { $0.a = a } } label: {
                            Image(systemName: a == "left" ? "text.alignleft" : a == "center" ? "text.aligncenter" : a == "right" ? "text.alignright" : "text.justify")
                                .font(.system(size: 15, weight: .medium)).foregroundStyle(Color(hex: "#342820"))
                                .frame(width: 44, height: 30)
                                .background(RoundedRectangle(cornerRadius: 7).fill(o.a == a ? Color.white : .clear).shadow(color: .black.opacity(o.a == a ? 0.12 : 0), radius: 4, y: 3))
                        }.buttonStyle(.plain)
                    }
                }
                .padding(2).background(RoundedRectangle(cornerRadius: 9).fill(theme.tint.opacity(0.1)))
            }
            .padding(.vertical, 4)

            label("Line spacing", String(format: "%.2f", o.lh).replacingOccurrences(of: "0$", with: "", options: .regularExpression) + "×")
            HStack(spacing: 12) {
                Image(systemName: "line.3.horizontal").font(.system(size: 13, weight: .semibold)).foregroundStyle(Color(hex: "#342820")).scaleEffect(y: 0.6)
                CardSlider(value: Binding(get: { o.lh }, set: { v in edit { $0.lh = (v * 100).rounded() / 100 } }), range: lhR, step: 0.05)
                Image(systemName: "line.3.horizontal").font(.system(size: 17)).foregroundStyle(Color(hex: "#342820")).scaleEffect(y: 1.3)
            }

            label("Letter spacing", (o.ls > 0 ? "+" : "") + "\(Int(o.ls))%")
            HStack(spacing: 12) {
                Text("AB").font(.sf(13, .bold)).foregroundStyle(Color(hex: "#342820"))
                CardSlider(value: Binding(get: { o.ls }, set: { v in edit { $0.ls = v.rounded() } }), range: -4...30, step: 1)
                Text("A B").font(.sf(13, .bold)).tracking(2).foregroundStyle(Color(hex: "#342820"))
            }

            label("Colour", o.c.isEmpty ? "Auto" : o.c.uppercased())
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    colorDot(on: o.c.isEmpty) {
                        Circle().fill(LinearGradient(stops: [.init(color: .white, location: 0.5), .init(color: Color(hex: "#342820"), location: 0.5)], startPoint: .topLeading, endPoint: .bottomTrailing))
                    } action: { edit { $0.c = "" } }
                    ForEach(Self.colors, id: \.self) { c in
                        colorDot(on: o.c == c) { Circle().fill(Color(hex: c)) } action: { edit { $0.c = c } }
                    }
                    ColorPicker("", selection: Binding(get: { customColor }, set: { col in
                        customColor = col
                        if let hex = col.hexString { edit { $0.c = hex } }
                    }), supportsOpacity: false)
                    .labelsHidden().frame(width: 30, height: 30)
                }
                .padding(.horizontal, 20).padding(.vertical, 4)
            }
            .padding(.horizontal, -20)

            label("Text position", "Whole card")
            HStack(spacing: 0) {
                ForEach(["top", "middle", "bottom"], id: \.self) { p in
                    let l = p.capitalized
                    Button { style.pos = p; style.save() } label: {
                        HStack(spacing: 6) {
                            Image(systemName: p == "top" ? "text.below.photo" : p == "middle" ? "doc.plaintext" : "text.above.photo").font(.system(size: 14))
                            Text(l).font(.sf(13, style.pos == p ? .semibold : .medium))
                        }
                        .foregroundStyle(Color(hex: "#342820"))
                        .frame(maxWidth: .infinity).frame(height: 34)
                        .background(RoundedRectangle(cornerRadius: 7).fill(style.pos == p ? Color.white : .clear).shadow(color: .black.opacity(style.pos == p ? 0.12 : 0), radius: 4, y: 3))
                    }.buttonStyle(.plain)
                }
            }
            .padding(2).background(RoundedRectangle(cornerRadius: 9).fill(theme.tint.opacity(0.1)))

            Button("Reset \(target == "Title" ? "title" : "poem") style") {
                edit { $0 = target == "Title" ? .titleDefault : .bodyDefault }
                toaster.show((target == "Title" ? "Title" : "Poem") + " style reset")
            }
            .font(.sf(15, .medium)).foregroundStyle(theme.tint)
            .frame(maxWidth: .infinity).padding(.top, 8)
        }
        .padding(.horizontal, 20).padding(.bottom, 40)
    }

    private func label(_ l: String, _ v: String) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(l.uppercased()).font(.sf(12, .semibold)).tracking(0.4).foregroundStyle(Color(hex: "#8A7262"))
            Spacer()
            Text(v).font(.sf(13, .medium).monospacedDigit()).foregroundStyle(Color(hex: "#5A4537"))
        }
        .padding(.top, 8)
    }
    private func miniSeg(_ items: [String], selection: String, _ set: @escaping (String) -> Void) -> some View {
        HStack(spacing: 0) {
            ForEach(items, id: \.self) { it in
                Button { withAnimation(.snappy) { set(it) } } label: {
                    Text(it).font(.sf(13, selection == it ? .semibold : .medium)).foregroundStyle(Color(hex: "#342820"))
                        .frame(maxWidth: .infinity).frame(height: 28)
                        .background(RoundedRectangle(cornerRadius: 7).fill(selection == it ? Color.white : .clear).shadow(color: .black.opacity(selection == it ? 0.12 : 0), radius: 4, y: 3))
                }.buttonStyle(.plain)
            }
        }
        .padding(2).background(RoundedRectangle(cornerRadius: 9).fill(theme.fill))
    }
    private func stepButton(_ t: String, disabled: Bool, _ a: @escaping () -> Void) -> some View {
        Button(action: a) {
            Text(t).font(.sf(22)).foregroundStyle(disabled ? Color(hex: "#C9B6A3") : Color(hex: "#342820")).frame(width: 40, height: 32)
        }.buttonStyle(.plain).disabled(disabled)
    }
    private func toggleBox(_ t: String, on: Bool, italic: Bool, _ a: @escaping () -> Void) -> some View {
        Button(action: a) {
            Text(t).font(italic ? .serifItalic(17) : .serif(17, .bold))
                .foregroundStyle(on ? .white : Color(hex: "#342820"))
                .frame(width: 44, height: 32)
                .background(RoundedRectangle(cornerRadius: 8).fill(on ? Color(hex: "#342820") : theme.tint.opacity(0.1)))
        }.buttonStyle(.plain)
    }
    private func colorDot<V: View>(on: Bool, @ViewBuilder _ fill: () -> V, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            fill().frame(width: 30, height: 30)
                .overlay(Circle().strokeBorder(.black.opacity(0.14), lineWidth: 1))
                .overlay(Circle().strokeBorder(on ? Color(hex: "#76513E") : .clear, lineWidth: 2).padding(-4))
                .padding(4)
        }.buttonStyle(.plain)
    }
}

struct CardSlider: View {
    @Binding var value: Double
    let range: ClosedRange<Double>
    let step: Double
    @Environment(\.theme) var theme
    var body: some View {
        GeometryReader { g in
            let w = g.size.width - 28
            let p = (value - range.lowerBound) / (range.upperBound - range.lowerBound)
            ZStack(alignment: .leading) {
                Capsule().fill(Color(hex: "#E8DCCF")).frame(height: 4).padding(.horizontal, 14)
                Capsule().fill(theme.tint).frame(width: max(0, w * p), height: 4).padding(.leading, 14)
                Circle().fill(.white)
                    .shadow(color: .black.opacity(0.12), radius: 2, y: 0.5)
                    .shadow(color: .black.opacity(0.12), radius: 7, y: 6)
                    .frame(width: 28, height: 28)
                    .offset(x: w * p)
            }
            .frame(height: 32)
            .contentShape(Rectangle())
            .gesture(DragGesture(minimumDistance: 0).onChanged { d in
                let x = min(max(0, d.location.x - 14), w)
                var v = range.lowerBound + Double(x / max(w, 1)) * (range.upperBound - range.lowerBound)
                v = (v / step).rounded() * step
                value = min(max(v, range.lowerBound), range.upperBound)
            })
        }
        .frame(height: 32)
    }
}

struct CardFace: View {
    @AppStorage("mpShowSig") private var showSig = true
    @AppStorage("mpWmText") private var wmText = ""
    @AppStorage("mpLogo") private var logo = ""
    let title: String
    let text: String
    let template: CardTemplate?
    let photo: UIImage?
    let aiSeed: Int?
    let style: CardStyle
    let author: String?
    var aiArt: String? = nil
    var aiFg: String? = nil
    var body: some View {
        let autoFg = aiArt != nil ? Color(hex: aiFg ?? "#FFFFFF") : (photo != nil || aiSeed != nil) ? Color.white : Color(hex: template?.fg ?? "#FFFFFF")
        GeometryReader { g in
            let k = g.size.width / 240
            ZStack(alignment: .topLeading) {
                if let aiArt { Image(aiArt).resizable().scaledToFill().frame(width: g.size.width, height: g.size.height).clipped() }
                else if let photo { Image(uiImage: photo).resizable().scaledToFill().frame(width: g.size.width, height: g.size.height).clipped(); Color.black.opacity(0.38) }
                else if let aiSeed { AIArt(seed: aiSeed) }
                else if let template { TemplateSwatch(t: template) }
                VStack(alignment: .leading, spacing: 0) {
                    if style.pos != "top" { Spacer(minLength: 0) }
                    textBlock(k: k, fg: autoFg)
                    if style.pos == "middle" { Spacer(minLength: 0) }
                    if style.pos == "bottom" { Spacer().frame(height: 18 * k) }
                    if style.pos == "top" { Spacer(minLength: 14 * k) }
                    HStack(alignment: .bottom) {
                        Text((author?.isEmpty == false) ? "— " + author! : "MY POETRY")
                            .font(.sf(10 * k, .semibold)).tracking(1.6 * k).foregroundStyle(autoFg.opacity(0.9))
                        Spacer(minLength: 6)
                        if showSig {
                            if !logo.isEmpty, let img = MediaStore.image(logo) {
                                Image(uiImage: img).resizable().scaledToFit().frame(height: 18 * k)
                            } else if !wmText.isEmpty {
                                Text(wmText).font(.sf(9 * k, .medium)).foregroundStyle(autoFg.opacity(0.75))
                            }
                        }
                    }
                }
                .padding(.horizontal, 28 * k).padding(.top, 30 * k).padding(.bottom, 26 * k)
                .frame(width: g.size.width, height: g.size.height, alignment: .topLeading)
            }
            .frame(width: g.size.width, height: g.size.height)
            .clipShape(RoundedRectangle(cornerRadius: 24 * k, style: .continuous))
            .shadow(color: .black.opacity(0.35), radius: 18 * k, y: 16 * k)
        }
    }

    private func textBlock(k: CGFloat, fg: Color) -> some View {
        let t = style.title, b = style.body
        return VStack(alignment: .leading, spacing: 14 * k) {
            Text(title.isEmpty ? "Untitled" : title)
                .font(t.font(scale: k)).tracking(t.tracking(scale: k)).lineSpacing(t.lineSpacing(scale: k))
                .foregroundStyle(t.c.isEmpty ? fg : Color(hex: t.c))
                .multilineTextAlignment(t.alignment)
                .frame(maxWidth: .infinity, alignment: t.frameAlignment)
                .shadow(color: .black.opacity(0.18), radius: 5)
            Text(text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "Your poem will appear here." : text.trimmingCharacters(in: .whitespacesAndNewlines))
                .font(b.font(scale: k)).tracking(b.tracking(scale: k)).lineSpacing(b.lineSpacing(scale: k))
                .foregroundStyle(b.c.isEmpty ? fg.opacity(0.95) : Color(hex: b.c))
                .multilineTextAlignment(b.alignment)
                .frame(maxWidth: .infinity, alignment: b.frameAlignment)
                .minimumScaleFactor(0.6)
        }
    }
}

extension Color {
    var hexString: String? {
        guard let c = UIColor(self).cgColor.converted(to: CGColorSpace(name: CGColorSpace.sRGB)!, intent: .defaultIntent, options: nil)?.components, c.count >= 3 else { return nil }
        return String(format: "#%02X%02X%02X", Int(c[0] * 255), Int(c[1] * 255), Int(c[2] * 255))
    }
}


struct TemplateSwatch: View {
    let t: CardTemplate
    var body: some View {
        ZStack {
            if let img = t.image { Image(img).resizable().scaledToFill() }
            else if let s = t.scene {
                SceneImage(name: "scene_\(s)")
                LinearGradient(colors: [Color(hex: "#0A080E").opacity(0.30), Color(hex: "#0A080E").opacity(0.45)], startPoint: .top, endPoint: .bottom)
            } else {
                LinearGradient(colors: [Color(hex: t.a ?? "#FFFFFF"), Color(hex: t.b ?? "#F5EFE6")], startPoint: .topLeading, endPoint: .bottomTrailing)
            }
        }
    }
}

struct AIArt: View {
    let seed: Int
    var body: some View {
        Canvas { ctx, size in
            var h = UInt32(truncatingIfNeeded: seed &* 2654435761)
            func r() -> Double { h = h &* 1664525 &+ 1013904223; return Double(h) / 4294967296 }
            let hue = r()
            ctx.fill(Path(CGRect(origin: .zero, size: size)), with: .linearGradient(Gradient(colors: [Color(hue: hue, saturation: 0.6, brightness: 0.9), Color(hue: (hue + 0.14).truncatingRemainder(dividingBy: 1), saturation: 0.55, brightness: 0.7)]), startPoint: .zero, endPoint: CGPoint(x: size.width, y: size.height)))
            for _ in 0..<7 {
                let c = CGPoint(x: r() * size.width, y: r() * size.height), R = (0.2 + r() * 0.3) * size.width
                ctx.fill(Path(ellipseIn: CGRect(x: c.x - R, y: c.y - R, width: R * 2, height: R * 2)),
                         with: .radialGradient(Gradient(colors: [Color(hue: (hue + r() * 0.33).truncatingRemainder(dividingBy: 1), saturation: 0.7, brightness: 0.8).opacity(0.7), .clear]), center: c, startRadius: 0, endRadius: R))
            }
        }
    }
}

struct PostSheet: View {
    let title: String
    let text: String
    let poemID: String?
    let scene: String
    let done: () -> Void
    @EnvironmentObject var store: Store
    @EnvironmentObject var explore: ExploreStore
    @EnvironmentObject var toaster: Toaster
    @Environment(\.theme) var theme
    @Environment(\.dismiss) var dismiss
    @State private var col: String?
    @State private var genre = "Nature"
    @State private var toProfile = true
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            SheetGrab().frame(maxWidth: .infinity)
            Text("Post poem").font(.sf(20, .bold))
            Text("Add to a collection").font(.sf(13, .semibold)).foregroundStyle(theme.label2)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(store.userCollections, id: \.self) { c in
                        Button { col = col == c ? nil : c } label: {
                            Text(c).font(.sf(14, .medium)).foregroundStyle(col == c ? theme.onTint : theme.label)
                                .padding(.horizontal, 14).frame(height: 34).background(Capsule().fill(col == c ? theme.tint : theme.fill))
                        }
                    }
                }
            }
            Text("Genre").font(.sf(13, .semibold)).foregroundStyle(theme.label2)
            Segmented(items: ["Love", "Nature", "Emotion"], selection: $genre)
            Toggle("Share on my profile in Explore", isOn: $toProfile).tint(theme.tint).font(.sf(15))
            Spacer()
            Button("Post") {
                let r = store.commit(poemID: poemID, title: title, text: text)
                let id = r?.poemID ?? poemID
                if let id {
                    if let col { store.addToCollection(id, col) }
                    store.setDone(id, true)
                }
                if toProfile { explore.addMyPost(title: title, text: text, scene: scene, genre: genre) }
                Haptic.success(); toaster.show(toProfile ? "Posted to your profile" : "Marked as finished")
                dismiss(); done()
            }.buttonStyle(PrimaryButton(full: true))
        }
        .padding(.horizontal, 20).padding(.bottom, 16)
        .background(theme.card)
    }
}

extension ExploreStore {
    func addMyPost(title: String, text: String, scene: String, genre: String) {
        let id = "my\(Int(Date().timeIntervalSince1970))"
        let sc = scene.replacingOccurrences(of: "scene_", with: "")
        let p = Post(id: id, sc: sc, pot: 0, i: "me", n: me.name, loc: me.loc, title: title.isEmpty ? "Untitled" : title,
                     lines: text.components(separatedBy: "\n"), likes: 0, cm: 0, read: "0", cap: title, tags: "#MyPoetry",
                     time: "JUST NOW", cms: [], g: genre)
        posts[id] = p
        order.insert(id, at: 0)
        profiles["me"]?.posts.insert(id, at: 0)
    }
}
