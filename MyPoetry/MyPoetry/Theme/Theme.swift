import SwiftUI

extension Color {
    init(hex: String, opacity: Double = 1) {
        var s = hex.trimmingCharacters(in: .whitespacesAndNewlines)
        if s.hasPrefix("#") { s.removeFirst() }
        var v: UInt64 = 0
        Scanner(string: s).scanHexInt64(&v)
        let r, g, b, a: Double
        if s.count == 8 {
            r = Double((v >> 24) & 0xFF) / 255; g = Double((v >> 16) & 0xFF) / 255
            b = Double((v >> 8) & 0xFF) / 255;  a = Double(v & 0xFF) / 255
        } else {
            r = Double((v >> 16) & 0xFF) / 255; g = Double((v >> 8) & 0xFF) / 255
            b = Double(v & 0xFF) / 255;         a = 1
        }
        self.init(.sRGB, red: r, green: g, blue: b, opacity: a * opacity)
    }
}

struct AppTheme: Identifiable, Equatable {
    let id: String
    let name: String
    let detail: String
    let bg: Color
    let card: Color
    let fill: Color
    let fill2: Color
    let sep: Color
    let tint: Color
    let onTint: Color
    let label: Color
    let label2: Color

    static let paper = AppTheme(id: "paper", name: "Paper", detail: "Clean white, cocoa ink",
        bg: Color(hex: "#FFFFFF"), card: Color(hex: "#FFFFFF"), fill: Color(hex: "#F3EFEA"), fill2: Color(hex: "#E8E0D6"),
        sep: Color(.sRGB, red: 70/255, green: 45/255, blue: 30/255, opacity: 0.10),
        tint: Color(hex: "#76513E"), onTint: .white, label: Color(hex: "#2B211B"), label2: Color(hex: "#7A6658"))
    static let parchment = AppTheme(id: "parchment", name: "Parchment", detail: "Warm cream, old pages",
        bg: Color(hex: "#F5EDE1"), card: Color(hex: "#FFFCF7"), fill: Color(hex: "#EBE0D0"), fill2: Color(hex: "#E0D1BD"),
        sep: Color(.sRGB, red: 90/255, green: 60/255, blue: 35/255, opacity: 0.13),
        tint: Color(hex: "#6F4A36"), onTint: Color(hex: "#FFFCF7"), label: Color(hex: "#2E2119"), label2: Color(hex: "#7C6555"))
    static let terracotta = AppTheme(id: "terracotta", name: "Terracotta", detail: "Clay red, sunlit",
        bg: Color(hex: "#FBF3EF"), card: Color(hex: "#FFFFFF"), fill: Color(hex: "#F4E4DC"), fill2: Color(hex: "#EBD3C7"),
        sep: Color(.sRGB, red: 120/255, green: 55/255, blue: 30/255, opacity: 0.12),
        tint: Color(hex: "#A24D2E"), onTint: .white, label: Color(hex: "#2E1C15"), label2: Color(hex: "#80625A"))
    static let sage = AppTheme(id: "sage", name: "Sage", detail: "Soft green, quiet",
        bg: Color(hex: "#F3F5EE"), card: Color(hex: "#FFFFFF"), fill: Color(hex: "#E6EADD"), fill2: Color(hex: "#D7DDCA"),
        sep: Color(.sRGB, red: 50/255, green: 70/255, blue: 40/255, opacity: 0.12),
        tint: Color(hex: "#4E6A43"), onTint: .white, label: Color(hex: "#1F261B"), label2: Color(hex: "#66705E"))

    static let all: [AppTheme] = [.paper, .parchment, .terracotta, .sage]
    static func named(_ id: String) -> AppTheme { all.first { $0.id == id } ?? .paper }
}

private struct ThemeKey: EnvironmentKey { static let defaultValue: AppTheme = .paper }
extension EnvironmentValues {
    var theme: AppTheme {
        get { self[ThemeKey.self] }
        set { self[ThemeKey.self] = newValue }
    }
}

enum Palette {
    static let ink = Color(hex: "#1C1C1E")
    static let brown = Color(hex: "#342820")
    static let hello = Color(hex: "#8A6A55")
    static let gray = Color(hex: "#8E8E93")
    static let finished = Color(hex: "#2F8A4C")
    static let finishedBg = Color(hex: "#E3F3E6")
    static let draft = Color(hex: "#B07A1E")
    static let paperPage = Color(hex: "#FBF6EC")
    static let instantOrange = Color(hex: "#E9A13B")
}

extension Font {
    static func sf(_ size: CGFloat, _ weight: Font.Weight = .regular) -> Font { .system(size: size, weight: weight, design: .default) }
    static func serif(_ size: CGFloat, _ weight: Font.Weight = .regular) -> Font { .system(size: size, weight: weight, design: .serif) }
    static func serifItalic(_ size: CGFloat, _ weight: Font.Weight = .regular) -> Font { .system(size: size, weight: weight, design: .serif).italic() }
}

enum Haptic {
    static func tap() { UIImpactFeedbackGenerator(style: .light).impactOccurred() }
    static func soft() { UIImpactFeedbackGenerator(style: .soft).impactOccurred() }
    static func success() { UINotificationFeedbackGenerator().notificationOccurred(.success) }
}

struct PressStyle: ButtonStyle {
    var scale: CGFloat = 0.95
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? scale : 1)
            .brightness(configuration.isPressed ? -0.03 : 0)
            .animation(.spring(response: 0.25, dampingFraction: 0.7), value: configuration.isPressed)
    }
}
extension ButtonStyle where Self == PressStyle {
    static var press: PressStyle { PressStyle() }
}
