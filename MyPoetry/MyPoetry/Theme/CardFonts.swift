import SwiftUI
import CoreText
enum CardFonts {
    struct Spec: Identifiable {
        let id: String
        let name: String
        var regular: String? = nil
        var bold: String? = nil
        var italic: String? = nil
        var boldItalic: String? = nil
        var variable = false
        var deva = false
    }

    static let all: [Spec] = [
        Spec(id: "sf", name: "SF Pro"),
        Spec(id: "ny", name: "New York"),
        Spec(id: "playfair", name: "Playfair", regular: "PlayfairDisplay-VF", italic: "PlayfairDisplay-Italic-VF", variable: true),
        Spec(id: "lora", name: "Lora", regular: "Lora-VF", italic: "Lora-Italic-VF", variable: true),
        Spec(id: "cormorant", name: "Cormorant", regular: "CormorantGaramond-VF", italic: "CormorantGaramond-Italic-VF", variable: true),
        Spec(id: "dmserif", name: "DM Serif", regular: "DMSerifDisplay-Regular", italic: "DMSerifDisplay-Italic"),
        Spec(id: "bask", name: "Baskerville", regular: "LibreBaskerville-VF", italic: "LibreBaskerville-Italic-VF", variable: true),
        Spec(id: "poppins", name: "Poppins", regular: "Poppins-Regular", bold: "Poppins-Bold", italic: "Poppins-Italic", boldItalic: "Poppins-BoldItalic"),
        Spec(id: "grotesk", name: "Grotesk", regular: "SpaceGrotesk-VF", variable: true),
        Spec(id: "caveat", name: "Caveat", regular: "Caveat-VF", variable: true),
        Spec(id: "dancing", name: "Dancing", regular: "DancingScript-VF", variable: true),
        Spec(id: "amatic", name: "Amatic", regular: "AmaticSC-Regular", bold: "AmaticSC-Bold"),
        Spec(id: "tiro", name: "Tiro Hindi", regular: "TiroDevanagariHindi-Regular", italic: "TiroDevanagariHindi-Italic", deva: true),
        Spec(id: "notoserif", name: "Noto Serif", regular: "NotoSerifDevanagari-VF", variable: true, deva: true),
        Spec(id: "kalam", name: "Kalam", regular: "Kalam-Regular", bold: "Kalam-Bold", deva: true),
        Spec(id: "rozha", name: "Rozha", regular: "RozhaOne-Regular", deva: true),
        Spec(id: "martel", name: "Martel", regular: "Martel-Regular", bold: "Martel-Bold", deva: true),
        Spec(id: "yatra", name: "Yatra", regular: "YatraOne-Regular", deva: true),
    ]

    static func spec(_ id: String) -> Spec { all.first { $0.id == id } ?? all[0] }

    private static var cache: [String: CTFontDescriptor] = [:]
    private static func descriptor(_ file: String) -> CTFontDescriptor? {
        if let d = cache[file] { return d }
        guard let url = Bundle.main.url(forResource: file, withExtension: "ttf"),
              let list = CTFontManagerCreateFontDescriptorsFromURL(url as CFURL) as? [CTFontDescriptor],
              let d = list.first else { return nil }
        cache[file] = d
        return d
    }
    static func font(_ id: String, size: CGFloat, bold: Bool, italic: Bool) -> Font {
        switch id {
        case "sf":
            let f = Font.system(size: size, weight: bold ? .bold : .regular, design: .default)
            return italic ? f.italic() : f
        case "ny":
            let f = Font.system(size: size, weight: bold ? .bold : .regular, design: .serif)
            return italic ? f.italic() : f
        default:
            if let ct = ctFont(id, size: size, bold: bold, italic: italic) { return Font(ct) }
            let f = Font.system(size: size, weight: bold ? .bold : .regular, design: .serif)
            return italic ? f.italic() : f
        }
    }

    static func ctFont(_ id: String, size: CGFloat, bold: Bool, italic: Bool) -> CTFont? {
        let s = spec(id)
        var file = s.regular
        var needSlant = false
        if bold && italic, let f = s.boldItalic { file = f }
        else if italic, let f = s.italic { file = f }
        else if bold && !s.variable, let f = s.bold { file = f }
        if italic && s.italic == nil && s.boldItalic == nil { needSlant = true }
        if bold && italic && s.boldItalic == nil, let f = s.italic, s.variable { file = f }
        guard let name = file, var desc = descriptor(name) else { return nil }

        if s.variable {
            let wght = 0x77676874
            let attrs: [CFString: Any] = [kCTFontVariationAttribute: [wght: bold ? 700 : 400]]
            desc = CTFontDescriptorCreateCopyWithAttributes(desc, attrs as CFDictionary)
        }
        if needSlant {
            var m = CGAffineTransform(a: 1, b: 0, c: 0.21, d: 1, tx: 0, ty: 0)
            return CTFontCreateWithFontDescriptor(desc, size, &m)
        }
        return CTFontCreateWithFontDescriptor(desc, size, nil)
    }
}

struct CardTextStyle: Codable, Equatable {
    var f: String
    var s: Double
    var b: Bool
    var i: Bool
    var c: String
    var a: String
    var lh: Double
    var ls: Double

    static let titleDefault = CardTextStyle(f: "sf", s: 24, b: true, i: false, c: "", a: "left", lh: 1.15, ls: 0)
    static let bodyDefault = CardTextStyle(f: "ny", s: 16, b: false, i: true, c: "", a: "left", lh: 1.5, ls: 0)

    var alignment: TextAlignment { a == "center" ? .center : a == "right" ? .trailing : .leading }
    var frameAlignment: Alignment { a == "center" ? .center : a == "right" ? .trailing : .leading }
    func font(scale k: CGFloat = 1) -> Font { CardFonts.font(f, size: CGFloat(s) * k, bold: b, italic: i) }
    func lineSpacing(scale k: CGFloat = 1) -> CGFloat { max(0, CGFloat(s) * k * CGFloat(lh - 1.2)) }
    func tracking(scale k: CGFloat = 1) -> CGFloat { CGFloat(s) * k * CGFloat(ls) / 100 }
}

struct CardStyle: Codable, Equatable {
    var pos = "middle"
    var title = CardTextStyle.titleDefault
    var body = CardTextStyle.bodyDefault

    static let key = "mpCardText"
    static func load() -> CardStyle {
        guard let d = UserDefaults.standard.data(forKey: key), let v = try? JSONDecoder().decode(CardStyle.self, from: d) else { return CardStyle() }
        return v
    }
    func save() { if let d = try? JSONEncoder().encode(self) { UserDefaults.standard.set(d, forKey: CardStyle.key) } }
}
