import SwiftUI
import WidgetKit

struct RGB: Equatable, Hashable {
    var r, g, b: Double
    var a = 1.0

    init(_ hex: UInt32, _ alpha: Double = 1) {
        r = Double(hex >> 16 & 0xFF) / 255
        g = Double(hex >> 8 & 0xFF) / 255
        b = Double(hex & 0xFF) / 255
        a = alpha
    }

    var color: Color { Color(.sRGB, red: r, green: g, blue: b, opacity: a) }

    func over(_ bg: RGB) -> RGB {
        var c = self
        c.r = r * a + bg.r * (1 - a); c.g = g * a + bg.g * (1 - a); c.b = b * a + bg.b * (1 - a); c.a = 1
        return c
    }

    var luminance: Double {
        func l(_ v: Double) -> Double { v <= 0.04045 ? v / 12.92 : pow((v + 0.055) / 1.055, 2.4) }
        return 0.2126 * l(r) + 0.7152 * l(g) + 0.0722 * l(b)
    }

    /// WCAG contrast ratio of this colour drawn on `bg`.
    func contrast(on bg: RGB) -> Double {
        let x = over(bg).luminance, y = bg.luminance
        return (max(x, y) + 0.05) / (min(x, y) + 0.05)
    }
}

enum ThemeFont: String, Codable, CaseIterable {
    case standard, rounded, serif, mono
    var design: Font.Design {
        switch self { case .standard: .default; case .rounded: .rounded; case .serif: .serif; case .mono: .monospaced }
    }
}

enum ThemeID: String, Codable, CaseIterable, Identifiable {
    case system, midnight, paper, aurora, terminal, sunset, forest, blueprint, bauhaus, sakura, graphite, synthwave, custom
    var id: String { rawValue }

    var name: String {
        switch self {
        case .system: "System"; case .midnight: "Midnight"; case .paper: "Paper"; case .aurora: "Aurora"
        case .terminal: "Terminal"; case .sunset: "Sunset"; case .forest: "Forest"; case .blueprint: "Blueprint"
        case .bauhaus: "Bauhaus"; case .sakura: "Sakura"; case .graphite: "Graphite"; case .synthwave: "Synthwave"
        case .custom: "My theme"
        }
    }

    var blurb: String {
        switch self {
        case .system: "Follows light and dark mode"
        case .midnight: "Deep navy, ice blue"
        case .paper: "Ink and vermilion on cream"
        case .aurora: "Northern lights over dark water"
        case .terminal: "Green phosphor, monospaced"
        case .sunset: "Coral into plum"
        case .forest: "Moss, brass, serif"
        case .blueprint: "White lines on drafting blue"
        case .bauhaus: "Primary shapes, heavy type"
        case .sakura: "Blossom pink, soft type"
        case .graphite: "Near-black, one orange mark"
        case .synthwave: "Neon horizon, 1984"
        case .custom: "Your own colours"
        }
    }
}

struct Theme: Equatable {
    enum Decor { case none, aurora, scanlines, grid, shapes, petals, horizon, rules, stars, hills, glow }

    var id: ThemeID
    var background: [RGB]
    var ink: RGB
    var ink2: RGB
    var accent: RGB
    var accent2: RGB
    var good: RGB
    var warn: RGB
    var bad: RGB
    var font: ThemeFont = .standard
    var display: Font.Weight = .semibold     // big numerals
    var width: Font.Width = .standard
    var capsHeaders = false
    var decor: Decor = .none
    var corner: CGFloat = 8                  // inner tiles
    var isMono = false                       // rendered by the system without colour

    var track: Color { ink.color.opacity(0.14) }
    var tile: Color { ink.color.opacity(0.08) }

    func font(_ size: CGFloat, _ weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight, design: font.design).width(width)
    }
    func number(_ size: CGFloat) -> Font { font(size, display).monospacedDigit() }

    func quality(_ level: Int) -> RGB { level <= 0 ? good : level == 1 ? warn : bad }

    static func make(_ id: ThemeID, dark: Bool, custom: CustomTheme) -> Theme {
        switch id {
        case .system where dark:
            Theme(id: id, background: [RGB(0x2A2A2E), RGB(0x1D1D20)], ink: RGB(0xFFFFFF), ink2: RGB(0xFFFFFF, 0.62),
                  accent: RGB(0x5AA9FF), accent2: RGB(0xFF7A70), good: RGB(0x3FD26B), warn: RGB(0xFFC53D), bad: RGB(0xFF7066))
        case .system:
            Theme(id: id, background: [RGB(0xFFFFFF), RGB(0xF5F5F7)], ink: RGB(0x1C1C1E), ink2: RGB(0x1C1C1E, 0.64),
                  accent: RGB(0x0A66D8), accent2: RGB(0xD6342A), good: RGB(0x1C8A3E), warn: RGB(0xAD6A00), bad: RGB(0xD6342A))
        case .midnight:
            Theme(id: id, background: [RGB(0x16213F), RGB(0x080D1E)], ink: RGB(0xEAF1FF), ink2: RGB(0xA9BBDF),
                  accent: RGB(0x8CC8FF), accent2: RGB(0xF6D28B), good: RGB(0x7FE0B0), warn: RGB(0xF6D28B), bad: RGB(0xFF9A96),
                  display: .thin, decor: .stars)
        case .paper:
            Theme(id: id, background: [RGB(0xF7F1E3), RGB(0xF1E8D4)], ink: RGB(0x2B2620), ink2: RGB(0x675C4C),
                  accent: RGB(0xBE3A22), accent2: RGB(0x2F5D73), good: RGB(0x4B7036), warn: RGB(0x9A6410), bad: RGB(0xBE3A22),
                  font: .serif, display: .regular, decor: .rules, corner: 2)
        case .aurora:
            Theme(id: id, background: [RGB(0x06222B), RGB(0x0B1230)], ink: RGB(0xEFFFFB), ink2: RGB(0xB5D9DA),
                  accent: RGB(0x6FF2C4), accent2: RGB(0xC9A2FF), good: RGB(0x6FF2C4), warn: RGB(0xFFDD80), bad: RGB(0xFF9FB0),
                  font: .rounded, display: .light, decor: .aurora, corner: 10)
        case .terminal:
            Theme(id: id, background: [RGB(0x07100A), RGB(0x050B07)], ink: RGB(0x7DFFA0), ink2: RGB(0x4FB86C),
                  accent: RGB(0xD7FFE0), accent2: RGB(0xFFC457), good: RGB(0x7DFFA0), warn: RGB(0xFFC457), bad: RGB(0xFF7B6B),
                  font: .mono, display: .medium, capsHeaders: true, decor: .scanlines, corner: 0)
        case .sunset:
            Theme(id: id, background: [RGB(0x962B40), RGB(0x3D164A)], ink: RGB(0xFFF8F0), ink2: RGB(0xFFDCCB),
                  accent: RGB(0xFFD37A), accent2: RGB(0xFFBFC0), good: RGB(0xD5F5A2), warn: RGB(0xFFD37A), bad: RGB(0xFFD0D0),
                  font: .rounded, display: .semibold, decor: .glow, corner: 12)
        case .forest:
            Theme(id: id, background: [RGB(0x24402F), RGB(0x13251B)], ink: RGB(0xF3EFDC), ink2: RGB(0xBDC9AE),
                  accent: RGB(0xE2B95B), accent2: RGB(0xA9D08E), good: RGB(0xA9D08E), warn: RGB(0xE2B95B), bad: RGB(0xF29B7E),
                  font: .serif, display: .medium, decor: .hills, corner: 6)
        case .blueprint:
            Theme(id: id, background: [RGB(0x164C8F), RGB(0x123F7A)], ink: RGB(0xFFFFFF), ink2: RGB(0xBFD6F2),
                  accent: RGB(0xFFE27A), accent2: RGB(0x9FE3FF), good: RGB(0xA6F0C0), warn: RGB(0xFFE27A), bad: RGB(0xFFB9AE),
                  font: .mono, display: .light, capsHeaders: true, decor: .grid, corner: 0)
        case .bauhaus:
            Theme(id: id, background: [RGB(0xF2EBDD), RGB(0xF2EBDD)], ink: RGB(0x161616), ink2: RGB(0x57524A),
                  accent: RGB(0xC7281C), accent2: RGB(0x1B4FA0), good: RGB(0x1B4FA0), warn: RGB(0x8F6200), bad: RGB(0xC7281C),
                  display: .black, width: .condensed, capsHeaders: true, decor: .shapes, corner: 0)
        case .sakura:
            Theme(id: id, background: [RGB(0xFFF3F5), RGB(0xFBDDE5)], ink: RGB(0x4A2636), ink2: RGB(0x835466),
                  accent: RGB(0xC23A6B), accent2: RGB(0x5D7A3A), good: RGB(0x4F6E2E), warn: RGB(0x9A5B12), bad: RGB(0xC22F45),
                  font: .rounded, display: .medium, decor: .petals, corner: 12)
        case .graphite:
            Theme(id: id, background: [RGB(0x17181A), RGB(0x101112)], ink: RGB(0xECEDEE), ink2: RGB(0x9B9EA3),
                  accent: RGB(0xFF8A3D), accent2: RGB(0xC9CCD1), good: RGB(0xC9CCD1), warn: RGB(0xFFB37D), bad: RGB(0xFF8A3D),
                  display: .bold, width: .expanded, corner: 4)
        case .synthwave:
            Theme(id: id, background: [RGB(0x1B0B3B), RGB(0x3A0F4F)], ink: RGB(0xF7ECFF), ink2: RGB(0xCBB0EE),
                  accent: RGB(0xFF7AD9), accent2: RGB(0x5CE6FF), good: RGB(0x5CE6FF), warn: RGB(0xFFD66B), bad: RGB(0xFF8FA0),
                  display: .heavy, width: .expanded, capsHeaders: true, decor: .horizon, corner: 3)
        case .custom:
            Theme(id: id, background: [RGB(custom.top), RGB(custom.bottom)], ink: RGB(custom.ink), ink2: RGB(custom.ink, 0.72),
                  accent: RGB(custom.accent), accent2: RGB(custom.ink), good: RGB(custom.accent), warn: RGB(custom.accent),
                  bad: RGB(custom.accent), font: custom.font, corner: 10)
        }
    }

    /// Desktop widgets fade to monochrome when a window is in front, and macOS can tint
    /// them. The background is gone then, so all inks become white at different strengths.
    var monochrome: Theme {
        var t = self
        t.ink = RGB(0xFFFFFF); t.ink2 = RGB(0xFFFFFF, 0.65)
        t.accent = RGB(0xFFFFFF); t.accent2 = RGB(0xFFFFFF, 0.75)
        t.good = t.ink; t.warn = t.ink; t.bad = t.ink
        t.decor = .none
        t.isMono = true
        return t
    }
}

extension EnvironmentValues {
    @Entry var theme: Theme = .make(.system, dark: false, custom: CustomTheme())
    @Entry var fmt = Fmt(settings: AppSettings())
}
