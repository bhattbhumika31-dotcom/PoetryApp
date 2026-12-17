import SwiftUI

struct LearnHomeView: View {
    @EnvironmentObject var learn: LearnStore
    @EnvironmentObject var router: Router
    @Environment(\.theme) var theme
    @State private var showBadges = false
    @State private var showStreak = false

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 0) {
                GreetingHeader(title: "Learn").padding(.top, 8)
                HStack(spacing: 8) {
                    chip(icon: "rosette", colors: ["#E8B04A", "#B77A1E"], bold: "\(learn.badgeCount)", rest: learn.badgeCount == 1 ? "badge" : "badges") { showBadges = true }
                    chip(icon: "flame.fill", colors: ["#FF9A3C", "#E8541E"], bold: "\(learn.streak)", rest: "days") { showStreak = true }
                }.padding(.top, 12)

                Button { router.push(.game("assoc", true)) } label: { hero }.buttonStyle(PressStyle(scale: 0.98)).padding(.top, 22)

                HStack(alignment: .firstTextBaseline) {
                    Text("Skills").font(.sf(22, .bold)).tracking(-0.4).foregroundStyle(Palette.ink)
                    Spacer()
                    Text("4 skills · 24 levels").font(.sf(14)).foregroundStyle(Palette.gray)
                }.padding(.top, 26)

                LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                    ForEach(learn.skillOrder, id: \.self) { k in
                        Button { router.push(.skill(k)) } label: { SkillCard(key: k) }.buttonStyle(.press)
                    }
                }.padding(.top, 12)
            }
            .padding(.horizontal, 20).padding(.bottom, 130)
        }
        .background(theme.bg)
        .sheet(isPresented: $showBadges) { LearnSheetView(page: .badges).presentationDetents([.fraction(0.9), .large]).presentationCornerRadius(32) }
        .sheet(isPresented: $showStreak) { LearnSheetView(page: .streak).presentationDetents([.fraction(0.9), .large]).presentationCornerRadius(32) }
    }

    private func chip(icon: String, colors: [String], bold: String, rest: String, _ a: @escaping () -> Void) -> some View {
        Button(action: a) {
            HStack(spacing: 6) {
                Image(systemName: icon).font(.system(size: 12, weight: .bold)).foregroundStyle(.white)
                    .frame(width: 24, height: 24).background(Circle().fill(LinearGradient(colors: colors.map { Color(hex: $0) }, startPoint: .top, endPoint: .bottom)))
                Text(bold).font(.sf(14, .bold)).foregroundStyle(theme.label)
                Text(rest).font(.sf(13)).foregroundStyle(theme.label2)
            }
            .padding(.leading, 5).padding(.trailing, 12).frame(height: 34)
            .background(Capsule().fill(theme.fill))
        }.buttonStyle(.press)
    }

    private var hero: some View {
        ZStack(alignment: .bottomLeading) {
            SceneImage(name: "learn_hero")
            LinearGradient(colors: [.black.opacity(0.25), .clear], startPoint: .leading, endPoint: .trailing)
            Fireflies()
            VStack(alignment: .leading, spacing: 2) {
                Text("Today’s challenge").font(.sf(13, .medium)).foregroundStyle(.white.opacity(0.85))
                Text("Word Association").font(.serif(23, .bold).italic()).foregroundStyle(.white)
                Spacer()
                Text("Level \(min((learn.cleared["assoc"] ?? 0) + 1, 3)) · build a 5-word thread").font(.sf(14, .medium)).foregroundStyle(.white.opacity(0.92))
            }
            .padding(16).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            Image(systemName: "arrow.right").font(.system(size: 17, weight: .semibold)).foregroundStyle(Color(hex: "#6B3E22"))
                .frame(width: 42, height: 42).background(Circle().fill(Color(hex: "#FFF6EA")))
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing).padding(14)
        }
        .frame(height: 118)
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .shadow(color: Color(hex: "#3B2030").opacity(0.3), radius: 12, y: 8)
    }
}

struct Fireflies: View {
    var body: some View {
        TimelineView(.animation) { tl in
            Canvas { ctx, size in
                let t = tl.date.timeIntervalSinceReferenceDate
                for i in 0..<5 {
                    let x = size.width * (0.45 + Double(i) * 0.11), y = size.height * (0.45 - sin(Double(i) * 0.9) * 0.18)
                    let a = 0.55 + 0.45 * sin(t * 2 + Double(i))
                    let r = 4.0
                    ctx.fill(Path(ellipseIn: CGRect(x: x - r * 2.5, y: y - r * 2.5, width: r * 5, height: r * 5)), with: .color(Color(hex: "#FFD98A").opacity(0.18 * a)))
                    ctx.fill(Path(ellipseIn: CGRect(x: x - r / 1.5, y: y - r / 1.5, width: r * 1.3, height: r * 1.3)), with: .color(Color(hex: "#FFE7A8").opacity(a)))
                }
                var p = Path(); p.move(to: CGPoint(x: size.width * 0.4, y: size.height * 0.5))
                p.addCurve(to: CGPoint(x: size.width, y: size.height * 0.15), control1: CGPoint(x: size.width * 0.6, y: size.height * 0.75), control2: CGPoint(x: size.width * 0.8, y: 0))
                ctx.stroke(p, with: .color(.white.opacity(0.35)), lineWidth: 1)
            }
        }.allowsHitTesting(false)
    }
}

struct SkillCard: View {
    let key: String
    @EnvironmentObject var learn: LearnStore
    var body: some View {
        let s = learn.skills[key]
        ZStack(alignment: .bottomLeading) {
            SceneImage(name: LearnStore.skillArt[key] ?? "learn_word")
            LinearGradient(colors: [.clear, Color(hex: "#0E0A14").opacity(0.6)], startPoint: .center, endPoint: .bottom)
            Text("\(learn.skillDone(key))/6").font(.sf(12, .bold)).foregroundStyle(.white)
                .padding(.horizontal, 8).frame(height: 22).background(Capsule().fill(.black.opacity(0.35)))
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing).padding(10)
            VStack(alignment: .leading, spacing: 1) {
                Text(s?.name ?? "").font(.sf(17, .bold)).foregroundStyle(.white)
                Text(s?.sub ?? "").font(.serifItalic(13)).foregroundStyle(.white.opacity(0.88))
            }.padding(12)
        }
        .frame(height: 190)
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .shadow(color: .black.opacity(0.15), radius: 10, y: 6)
    }
}

struct SkillView: View {
    let skill: String
    @EnvironmentObject var learn: LearnStore
    @EnvironmentObject var router: Router
    @Environment(\.theme) var theme
    @Environment(\.dismiss) var dismiss
    var body: some View {
        let s = learn.skills[skill]
        let tint = (LearnStore.skillTint[skill] ?? ["#3B2030", "#94566A"]).map { Color(hex: $0) }
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 0) {
                ZStack(alignment: .bottomLeading) {
                    SceneImage(name: LearnStore.skillArt[skill] ?? "learn_word")
                    LinearGradient(colors: [.clear, .black.opacity(0.55)], startPoint: .top, endPoint: .bottom)
                    VStack(alignment: .leading, spacing: 6) {
                        Button { dismiss() } label: {
                            Image(systemName: "chevron.left").font(.system(size: 18, weight: .semibold)).foregroundStyle(.white)
                                .frame(width: 40, height: 40).background(Circle().fill(.white.opacity(0.2)))
                        }
                        Spacer()
                        Text(s?.name ?? "").font(.sf(30, .bold)).foregroundStyle(.white)
                        Text(s?.desc ?? "").font(.serifItalic(16)).foregroundStyle(.white.opacity(0.9))
                    }.padding(.horizontal, 20).padding(.top, 60).padding(.bottom, 20)
                }
                .frame(height: 300)

                Text("2 games · \(learn.skillDone(skill)) of 6 levels done").font(.sf(17, .semibold)).foregroundStyle(theme.label)
                    .padding(.horizontal, 20).padding(.top, 20).padding(.bottom, 12)
                ForEach(Array((s?.games ?? []).enumerated()), id: \.offset) { i, g in
                    let G = learn.games[g]
                    let c = learn.cleared[g] ?? 0
                    Button { router.push(.game(g, false)) } label: {
                        HStack(alignment: .top, spacing: 14) {
                            Text("\(i + 1)").font(.serif(20, .bold)).foregroundStyle(.white)
                                .frame(width: 44, height: 44).background(RoundedRectangle(cornerRadius: 13).fill(LinearGradient(colors: tint, startPoint: .topLeading, endPoint: .bottomTrailing)))
                            VStack(alignment: .leading, spacing: 4) {
                                Text(G?.name ?? "").font(.sf(17, .semibold)).foregroundStyle(theme.label)
                                Text(G?.blurb ?? "").font(.sf(14)).foregroundStyle(theme.label2).multilineTextAlignment(.leading)
                                HStack(spacing: 6) {
                                    ForEach(0..<3, id: \.self) { l in
                                        Text((l < c ? "✓ " : "") + "Level \(l + 1)").font(.sf(11, .semibold))
                                            .foregroundStyle(l < c ? Palette.finished : l == c ? Color(hex: "#6B3E22") : theme.label2)
                                            .padding(.horizontal, 8).frame(height: 22)
                                            .background(Capsule().fill(l < c ? Palette.finishedBg : l == c ? Color(hex: "#FBE7D2") : theme.fill))
                                    }
                                }.padding(.top, 4)
                            }
                            Spacer()
                            Image(systemName: "play.fill").font(.system(size: 14)).foregroundStyle(Color(hex: "#FFF6EA"))
                                .frame(width: 38, height: 38).background(Circle().fill(Color(hex: "#6B3E22")))
                        }
                        .padding(14)
                        .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(theme.card))
                        .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).strokeBorder(theme.sep))
                        .shadow(color: .black.opacity(0.05), radius: 8, y: 4)
                    }
                    .buttonStyle(PressStyle(scale: 0.98))
                    .padding(.horizontal, 20).padding(.bottom, 12)
                }
            }
            .padding(.bottom, 120)
        }
        .ignoresSafeArea(edges: .top)
        .background(theme.bg)
    }
}
