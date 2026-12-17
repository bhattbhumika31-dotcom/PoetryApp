import SwiftUI

enum LearnSheetPage: Hashable, Identifiable {
    case streak
    case badges
    case badge(String, from: String)
    var id: String {
        switch self {
        case .streak: return "streak"
        case .badges: return "badges"
        case .badge(let b, let f): return "badge-\(b)-\(f)"
        }
    }
}

struct LearnSheetView: View {
    @State var page: LearnSheetPage
    @EnvironmentObject var learn: LearnStore
    @EnvironmentObject var router: Router
    @Environment(\.theme) var theme
    @Environment(\.dismiss) var dismiss
    private let ink = Color(hex: "#2B211B")
    private let mute = Color(hex: "#8A6A55")

    var body: some View {
        VStack(spacing: 0) {
            Capsule().fill(Color(hex: "#E3D9CE")).frame(width: 40, height: 5).padding(.top, 8)
            header
            ScrollView(showsIndicators: false) {
                Group {
                    switch page {
                    case .streak: streakPage
                    case .badges: badgesPage
                    case .badge(let id, let from): badgePage(id, from: from)
                    }
                }
                .padding(.horizontal, 20).padding(.bottom, 40)
            }
        }
        .background(Color.white)
        .animation(.snappy, value: page)
    }

    private var header: some View {
        ZStack {
            Text(title).font(.sf(19, .bold)).foregroundStyle(ink)
            HStack {
                if case .badge(_, let from) = page {
                    Button { withAnimation(.snappy) { page = from == "streak" ? .streak : .badges } } label: {
                        Image(systemName: "chevron.left").font(.system(size: 16, weight: .bold)).foregroundStyle(ink)
                            .frame(width: 34, height: 34).background(Circle().fill(theme.fill))
                    }.accessibilityLabel("Back")
                }
                Spacer()
                Button { dismiss() } label: {
                    Image(systemName: "xmark").font(.system(size: 13, weight: .heavy)).foregroundStyle(ink)
                        .frame(width: 34, height: 34).background(Circle().fill(theme.fill))
                }.accessibilityLabel("Close")
            }
        }
        .padding(.horizontal, 20).padding(.top, 10).padding(.bottom, 12)
    }
    private var title: String {
        switch page { case .streak: return "Streak"; case .badges: return "Badges"; case .badge: return "" }
    }

    private var streakPage: some View {
        let cal = Calendar(identifier: .gregorian)
        let now = Date()
        let y = cal.component(.year, from: now), m = cal.component(.month, from: now), td = cal.component(.day, from: now)
        let days = cal.range(of: .day, in: .month, for: now)?.count ?? 30
        let firstDate = cal.date(from: DateComponents(year: y, month: m, day: 1)) ?? now
        let first = (cal.component(.weekday, from: firstDate) + 5) % 7      // Monday first
        var lit = Set<Int>()
        for k in 1...max(1, learn.streak) where td - k >= 1 { lit.insert(td - k) }
        for o in [9, 10, 11] where td - o >= 1 { lit.insert(td - o) }
        let month = DateFormatter().configured { $0.locale = Locale(identifier: "en_US"); $0.dateFormat = "MMMM" }.string(from: now)
        let stk = learn.badges.filter { ["kindling", "steady", "moon"].contains($0.id) }

        return VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 18) {
                ZStack {
                    RoundedRectangle(cornerRadius: 28, style: .continuous).fill(Color(hex: "#F8F0E6"))
                    FlameMark().frame(width: 40, height: 50)
                }
                .frame(width: 92, height: 92)
                VStack(alignment: .leading, spacing: 2) {
                    Text("\(learn.streak) day\(learn.streak == 1 ? "" : "s")").font(.serif(38, .bold).italic()).foregroundStyle(ink)
                    Text("Play one game today to keep the ink wet.").font(.sf(15)).foregroundStyle(mute)
                }
            }
            HStack(spacing: 10) {
                stat("\(learn.streak)", "Current"); stat("\(learn.best)", "Best"); stat("\(lit.count)", "Days in \(month)")
            }
            VStack(alignment: .leading, spacing: 12) {
                Text("\(month) \(String(y))").font(.sf(16, .bold)).foregroundStyle(ink)
                let cols = Array(repeating: GridItem(.flexible(), spacing: 0), count: 7)
                LazyVGrid(columns: cols, spacing: 10) {
                    ForEach(Array(["M", "T", "W", "T", "F", "S", "S"].enumerated()), id: \.offset) { _, d in
                        Text(d).font(.sf(12, .semibold)).foregroundStyle(mute)
                    }
                    ForEach(0..<first, id: \.self) { _ in Color.clear.frame(height: 34) }
                    ForEach(1...days, id: \.self) { d in
                        let col = (first + d - 1) % 7
                        let on = lit.contains(d)
                        let joinL = on && lit.contains(d - 1) && col != 0
                        let joinR = on && lit.contains(d + 1) && col != 6
                        ZStack {
                            if on {
                                UnevenRoundedRectangle(topLeadingRadius: joinL ? 0 : 17, bottomLeadingRadius: joinL ? 0 : 17,
                                                       bottomTrailingRadius: joinR ? 0 : 17, topTrailingRadius: joinR ? 0 : 17, style: .continuous)
                                    .fill(LinearGradient(colors: [Color(hex: "#F0A055"), Color(hex: "#E2662E")], startPoint: .top, endPoint: .bottom))
                                    .padding(.leading, joinL ? 0 : 4).padding(.trailing, joinR ? 0 : 4)
                            }
                            if d == td && !on {
                                Circle().strokeBorder(Color(hex: "#E2A27A"), style: StrokeStyle(lineWidth: 1.6, dash: [3, 3])).frame(width: 34, height: 34)
                            }
                            Text("\(d)").font(.sf(15, .semibold))
                                .foregroundStyle(on ? .white : d > td ? Color(hex: "#CDBFB2") : Color(hex: "#5A4537"))
                        }
                        .frame(height: 34)
                    }
                }
            }
            .padding(16)
            .background(RoundedRectangle(cornerRadius: 22, style: .continuous).strokeBorder(Color(hex: "#342820").opacity(0.1)))

            Button {
                dismiss()
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { router.push(.game("assoc", true)) }
            } label: {
                Text("Keep it lit · today’s challenge").font(.sf(17, .semibold)).foregroundStyle(Color(hex: "#FFF6EA"))
                    .frame(maxWidth: .infinity).frame(height: 54)
                    .background(Capsule().fill(theme.tint)).shadow(color: theme.tint.opacity(0.45), radius: 10, y: 8)
            }.buttonStyle(.press)

            HStack(alignment: .firstTextBaseline) {
                Text("Streak badges").font(.sf(19, .bold)).foregroundStyle(ink)
                Spacer()
                Button("All badges") { withAnimation(.snappy) { page = .badges } }.font(.sf(16, .semibold)).foregroundStyle(theme.tint)
            }
            .padding(.top, 10)
            HStack(alignment: .top) {
                ForEach(stk) { b in
                    let pr = b.progress(learn)
                    Button { withAnimation(.snappy) { page = .badge(b.id, from: "streak") } } label: {
                        VStack(spacing: 6) {
                            BadgeMedal(badge: b, earned: learn.earned(b), progress: Double(pr.0) / Double(pr.1), size: 64)
                            Text(b.name).font(.sf(15, .bold)).foregroundStyle(ink).padding(.top, 4)
                            Text(learn.earned(b) ? "Earned" : "\(min(pr.0, pr.1)) / \(pr.1) \(b.unit)").font(.sf(13, .semibold)).foregroundStyle(mute)
                        }
                        .frame(maxWidth: .infinity)
                    }.buttonStyle(.press)
                }
            }
        }
    }
    private func stat(_ v: String, _ l: String) -> some View {
        VStack(spacing: 2) {
            Text(v).font(.sf(22, .bold)).foregroundStyle(Color(hex: "#5A4537"))
            Text(l).font(.sf(12.5, .semibold)).foregroundStyle(mute).lineLimit(1).minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity).frame(height: 68)
        .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(theme.fill))
    }

    private var badgesPage: some View {
        let n = learn.badgeCount, total = learn.badges.count
        return VStack(spacing: 22) {
            VStack(alignment: .leading, spacing: 6) {
                Text("\(n) of \(total)").font(.serif(30, .bold).italic()).foregroundStyle(ink)
                Text(n == total ? "Every badge earned. You’re a wordsmith." : "Each badge is a small poem you’ve practised. Tap one to see how to earn it.")
                    .font(.sf(15)).foregroundStyle(Color(hex: "#5A4537"))
                GeometryReader { g in
                    ZStack(alignment: .leading) {
                        Capsule().fill(Color(hex: "#E6DACB"))
                        Capsule().fill(LinearGradient(colors: [Color(hex: "#C98A2E"), Color(hex: "#E8B04A")], startPoint: .leading, endPoint: .trailing))
                            .frame(width: max(8, g.size.width * CGFloat(n) / CGFloat(max(total, 1))))
                    }
                }
                .frame(height: 8).padding(.top, 8)
            }
            .padding(18)
            .background(RoundedRectangle(cornerRadius: 24, style: .continuous).fill(theme.fill))

            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 3), spacing: 22) {
                ForEach(learn.badges) { b in
                    let pr = b.progress(learn)
                    Button { withAnimation(.snappy) { page = .badge(b.id, from: "badges") } } label: {
                        VStack(spacing: 4) {
                            BadgeMedal(badge: b, earned: learn.earned(b), progress: Double(pr.0) / Double(pr.1), size: 72)
                            Text(b.name).font(.sf(15, .bold)).foregroundStyle(ink).lineLimit(1).minimumScaleFactor(0.8).padding(.top, 8)
                            Text(learn.earned(b) ? "Earned" : "\(min(pr.0, pr.1)) / \(pr.1)").font(.sf(14, .semibold)).foregroundStyle(mute)
                        }
                    }.buttonStyle(.press)
                }
            }
        }
    }
    private func badgePage(_ id: String, from: String) -> some View {
        let b = learn.badges.first { $0.id == id } ?? learn.badges[0]
        let e = learn.earned(b), pr = b.progress(learn)
        return VStack(spacing: 14) {
            BadgeMedal(badge: b, earned: e, progress: Double(pr.0) / Double(pr.1), size: 132).padding(.top, 4)
            Text(b.name).font(.serif(28, .bold)).foregroundStyle(ink)
            Text(b.detail).font(.sf(16)).foregroundStyle(Color(hex: "#5A4537")).multilineTextAlignment(.center).padding(.horizontal, 10)
            if e {
                Text("✓ Earned").font(.sf(15, .semibold)).foregroundStyle(Palette.finished)
                    .padding(.horizontal, 14).frame(height: 32).background(Capsule().fill(Palette.finishedBg))
            } else {
                VStack(spacing: 8) {
                    GeometryReader { g in
                        ZStack(alignment: .leading) {
                            Capsule().fill(Color(hex: "#E6DACB"))
                            Capsule().fill(Color(hex: b.g[1])).frame(width: max(8, g.size.width * min(1, CGFloat(pr.0) / CGFloat(pr.1))))
                        }
                    }.frame(height: 8)
                    Text("\(min(pr.0, pr.1)) of \(pr.1) \(b.unit)").font(.sf(14, .semibold)).foregroundStyle(mute)
                }
                .padding(.horizontal, 30).padding(.top, 6)
                if let cta = b.cta {
                    Button {
                        dismiss()
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                            switch cta {
                            case .skill(let k): router.push(.skill(k))
                            case .game(let g, let h): router.push(.game(g, h))
                            }
                        }
                    } label: {
                        Text("Start now").font(.sf(17, .semibold)).foregroundStyle(Color(hex: "#FFF6EA"))
                            .frame(maxWidth: .infinity).frame(height: 52).background(Capsule().fill(theme.tint))
                    }
                    .buttonStyle(.press).padding(.top, 10)
                } else {
                    Text("Play any game once a day to grow your streak.").font(.sf(14).italic()).foregroundStyle(mute).padding(.top, 6)
                }
            }
        }
        .frame(maxWidth: .infinity)
    }
}

extension DateFormatter {
    func configured(_ f: (DateFormatter) -> Void) -> DateFormatter { f(self); return self }
}
struct FlameMark: View {
    var body: some View {
        ZStack(alignment: .bottom) {
            Image(systemName: "flame.fill").resizable().scaledToFit()
                .foregroundStyle(LinearGradient(colors: [Color(hex: "#E7A36E"), Color(hex: "#C9774A")], startPoint: .top, endPoint: .bottom))
            Ellipse().fill(Color(hex: "#FFE3A3")).frame(width: 14, height: 18).offset(y: -4)
        }
    }
}

struct BadgeMedal: View {
    let badge: Badge
    let earned: Bool
    var progress: Double = 0
    let size: CGFloat
    static let icons = ["flame": "flame", "thread": "point.3.connected.trianglepath.dotted", "rhyme": "waveform.path.ecg",
                        "form": "doc.text", "device": "sparkles", "hoard": "takeoutbag.and.cup.and.straw",
                        "ear": "ear", "perfect": "star", "steady": "pencil", "bloom": "camera.macro",
                        "moon": "moon", "smith": "leaf", "kindling": "flame"]
    var body: some View {
        let icon = Self.icons[badge.id] ?? badge.icon
        ZStack {
            if earned {
                Circle().fill(LinearGradient(colors: [Color(hex: badge.g[0]), Color(hex: badge.g[1])], startPoint: .top, endPoint: .bottom))
                    .padding(size * 0.06)
                    .background(Circle().fill(LinearGradient(colors: [Color(hex: badge.g[1]).opacity(0.55), Color(hex: "#F6C564")], startPoint: .top, endPoint: .bottom)))
                    .shadow(color: Color(hex: badge.g[1]).opacity(0.45), radius: size * 0.12, y: size * 0.08)
                Circle().strokeBorder(.white.opacity(0.45), lineWidth: 1.5).padding(size * 0.1)
                Image(systemName: icon).font(.system(size: size * 0.3, weight: .semibold)).foregroundStyle(.white)
            } else {
                Circle().fill(Color(hex: "#F4EFE8"))
                Circle().strokeBorder(Color(hex: "#E8DFD3"), lineWidth: size * 0.075)
                if progress > 0 {
                    Circle().trim(from: 0, to: min(1, progress))
                        .stroke(Color(hex: badge.g[1]), style: StrokeStyle(lineWidth: size * 0.075, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                        .padding(size * 0.0375)
                }
                Image(systemName: icon).font(.system(size: size * 0.28, weight: .light)).foregroundStyle(Color(hex: "#B7A796"))
                Image(systemName: "lock.fill").font(.system(size: size * 0.13)).foregroundStyle(Color(hex: "#8A6A55"))
                    .frame(width: size * 0.3, height: size * 0.3)
                    .background(Circle().fill(.white).shadow(color: .black.opacity(0.12), radius: 3, y: 1))
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
                    .offset(x: size * 0.02, y: size * 0.02)
            }
        }
        .frame(width: size, height: size)
    }
}
