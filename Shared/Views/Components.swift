import AppIntents
import SwiftUI

// MARK: Text

extension View {
    /// Theme font + ink in one step.
    func styled(_ theme: Theme, _ size: CGFloat, _ weight: Font.Weight = .regular, _ color: RGB? = nil) -> some View {
        font(theme.font(size, weight)).foregroundStyle((color ?? theme.ink).color)
    }
}

struct Header: View {
    @Environment(\.theme) var t
    var title: String
    var symbol: String?
    var trailing: String?

    var body: some View {
        HStack(spacing: 5) {
            if let symbol {
                Image(systemName: symbol).font(.system(size: 11, weight: .semibold)).foregroundStyle(t.accent.color).widgetAccentable()
            }
            Text(t.capsHeaders ? title.uppercased() : title)
                .font(t.font(t.capsHeaders ? 10 : 12, .semibold))
                .tracking(t.capsHeaders && t.width != .expanded ? 0.8 : 0)
                .foregroundStyle(t.ink2.color)
            Spacer(minLength: 2)
            if let trailing { Text(trailing).font(t.font(11, .medium).monospacedDigit()).foregroundStyle(t.ink2.color) }
        }
        .lineLimit(1)
        .minimumScaleFactor(0.75)
    }
}

/// Shown instead of data whenever there is none. Never fills in made-up values.
struct Notice: View {
    @Environment(\.theme) var t
    var symbol: String
    var title: String
    var message: String

    var body: some View {
        VStack(spacing: 5) {
            Image(systemName: symbol).font(.system(size: 22, weight: .regular)).foregroundStyle(t.accent.color).widgetAccentable()
                .padding(.bottom, 1)
            Text(title).styled(t, 13, .semibold)
            Text(message).styled(t, 11, .regular, t.ink2)
        }
        .multilineTextAlignment(.center)
        .minimumScaleFactor(0.8)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

/// Unwraps a feed or explains why there is nothing to show.
struct FeedView<Value, Content: View>: View {
    var feed: Feed<Value>
    var what: String                       // "weather", "events", …
    var setup: (title: String, message: String) = ("Choose a city", "Open DeskWidgets to pick one.")
    var access = "Calendar"
    @ViewBuilder var content: (Value) -> Content

    var body: some View {
        switch feed {
        case .ready(let v, _): content(v)
        case .needsSetup: Notice(symbol: "mappin.and.ellipse", title: setup.title, message: setup.message)
        case .notDetermined: Notice(symbol: "lock.open", title: "Allow \(access)", message: "Open DeskWidgets to give access.")
        case .denied: Notice(symbol: "lock.fill", title: "No access to \(access)", message: "Turn it on in System Settings, Privacy & Security.")
        case .failed(let why): Notice(symbol: "wifi.slash", title: "No \(what)", message: why + ". It will try again soon.")
        }
    }
}

/// "14:05" next to data older than its normal refresh.
struct StaleTag: View {
    @Environment(\.theme) var t
    @Environment(\.fmt) var fmt
    var date: Date?
    var body: some View {
        if let date {
            let sameDay = Calendar.current.isDateInToday(date)
            Label("Saved \(sameDay ? fmt.time(date) : fmt.template("dMMM", date))", systemImage: "clock.arrow.circlepath")
                .styled(t, 9.5, .medium, t.warn).labelStyle(.titleAndIcon).lineLimit(1)
        }
    }
}

// MARK: Shapes

struct Ring<Label: View>: View {
    @Environment(\.theme) var t
    var progress: Double
    var width: CGFloat = 8
    var color: RGB?
    @ViewBuilder var label: () -> Label

    var body: some View {
        ZStack {
            Circle().stroke(t.track, lineWidth: width)
            Circle().trim(from: 0, to: max(0.0001, min(1, progress)))
                .stroke((color ?? t.accent).color, style: StrokeStyle(lineWidth: width, lineCap: t.corner == 0 ? .butt : .round))
                .rotationEffect(.degrees(-90))
                .widgetAccentable()
            label().padding(width + 6)
        }
        .padding(width / 2)
    }
}

struct Bar: View {
    @Environment(\.theme) var t
    var progress: Double
    var height: CGFloat = 8
    var color: RGB?

    var body: some View {
        GeometryReader { g in
            let r = min(height / 2, t.corner)
            ZStack(alignment: .leading) {
                RoundedRectangle(cornerRadius: r).fill(t.track)
                RoundedRectangle(cornerRadius: r).fill((color ?? t.accent).color)
                    .frame(width: max(progress > 0 ? height * 0.6 : 0, g.size.width * min(1, max(0, progress))))
                    .widgetAccentable()
            }
        }
        .frame(height: height)
    }
}

struct Sparkline: Shape {
    var values: [Double]
    func path(in r: CGRect) -> Path {
        guard values.count > 1, let lo = values.min(), let hi = values.max() else { return Path() }
        let span = hi - lo == 0 ? 1 : hi - lo
        return Path { p in
            for (i, v) in values.enumerated() {
                let pt = CGPoint(x: r.minX + r.width * CGFloat(i) / CGFloat(values.count - 1),
                                 y: hi == lo ? r.midY : r.maxY - r.height * CGFloat((v - lo) / span))
                i == 0 ? p.move(to: pt) : p.addLine(to: pt)
            }
        }
    }
}

// MARK: Controls

struct GlyphButton<I: AppIntent>: View {
    @Environment(\.theme) var t
    var symbol: String
    var label: String
    var intent: I
    var prominent = false
    var size: CGFloat = 30

    var body: some View {
        Button(intent: intent) {
            Image(systemName: symbol)
                .font(.system(size: size * 0.42, weight: .bold))
                .foregroundStyle(prominent && !t.isMono ? t.background.last!.color : t.ink.color)
                .frame(width: size, height: size)
                .background(prominent && !t.isMono ? t.accent.color : t.ink.color.opacity(0.13),
                            in: RoundedRectangle(cornerRadius: t.corner == 0 ? 0 : max(size / 2, t.corner)))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }
}

struct Tick: View {
    @Environment(\.theme) var t
    var done: Bool
    var color: RGB?
    var size: CGFloat = 16

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: t.corner == 0 ? 0 : size / 2)
        ZStack {
            if done {
                shape.fill((color ?? t.accent).color.opacity(t.isMono ? 0.35 : 1))
                Image(systemName: "checkmark").font(.system(size: size * 0.55, weight: .black))
                    .foregroundStyle(t.isMono ? t.ink.color : t.background.last!.color)
            } else {
                shape.strokeBorder((color ?? t.ink2).color, lineWidth: 1.5)
            }
        }
        .frame(width: size, height: size)
        .contentShape(Rectangle())
    }
}

// MARK: Backgrounds

struct ThemeBackground: View {
    var theme: Theme

    var body: some View {
        ZStack {
            LinearGradient(colors: theme.background.map(\.color), startPoint: .top, endPoint: .bottom)
            decor
        }
        .clipped()
    }

    @ViewBuilder private var decor: some View {
        switch theme.decor {
        case .none: EmptyView()
        case .aurora:
            GeometryReader { g in
                let w = g.size.width, h = g.size.height
                ZStack {
                    Ellipse().fill(RGB(0x1FA98A, 0.42).color).frame(width: w * 0.9, height: h * 0.34)
                        .rotationEffect(.degrees(-18)).position(x: w * 0.25, y: h * 0.16)
                    Ellipse().fill(RGB(0x6A4BC4, 0.45).color).frame(width: w * 0.8, height: h * 0.36)
                        .rotationEffect(.degrees(14)).position(x: w * 0.85, y: h * 0.3)
                }
                .blur(radius: min(w, h) * 0.13)
            }
        case .glow:
            GeometryReader { g in
                RadialGradient(colors: [RGB(0xFF8A4C, 0.26).color, .clear], center: UnitPoint(x: 0.85, y: 0),
                               startRadius: 0, endRadius: max(g.size.width, g.size.height) * 0.75)
            }
        case .stars:
            Canvas { ctx, size in
                var rng = SeededRandom(seed: 7)
                for _ in 0..<Int(size.width * size.height / 900) {
                    let r = CGFloat.random(in: 0.3...0.95, using: &rng)
                    let p = CGPoint(x: .random(in: 0...size.width, using: &rng), y: .random(in: 0...size.height, using: &rng))
                    ctx.fill(Path(ellipseIn: CGRect(x: p.x, y: p.y, width: r * 2, height: r * 2)),
                             with: .color(.white.opacity(.random(in: 0.08...0.4, using: &rng))))
                }
            }
        case .scanlines:
            Canvas { ctx, size in
                for y in stride(from: 0, to: size.height, by: 3) {
                    ctx.fill(Path(CGRect(x: 0, y: y, width: size.width, height: 1)), with: .color(RGB(0x7DFFA0, 0.045).color))
                }
            }
        case .grid:
            Canvas { ctx, size in
                for (step, alpha) in [(10.0, 0.05), (50.0, 0.10)] {
                    var p = Path()
                    for x in stride(from: 0, through: size.width, by: step) { p.move(to: .init(x: x, y: 0)); p.addLine(to: .init(x: x, y: size.height)) }
                    for y in stride(from: 0, through: size.height, by: step) { p.move(to: .init(x: 0, y: y)); p.addLine(to: .init(x: size.width, y: y)) }
                    ctx.stroke(p, with: .color(.white.opacity(alpha)), lineWidth: 0.7)
                }
            }
        case .rules:
            Canvas { ctx, size in
                for y in stride(from: 22.0, to: size.height, by: 18) {
                    ctx.fill(Path(CGRect(x: 0, y: y, width: size.width, height: 0.6)), with: .color(RGB(0x6B5B45, 0.10).color))
                }
            }
        case .shapes:
            GeometryReader { g in
                let s = min(g.size.width, g.size.height)
                ZStack {
                    Circle().fill(RGB(0xE2B21F, 0.55).color).frame(width: s * 0.4).position(x: g.size.width - s * 0.04, y: g.size.height - s * 0.02)
                    Rectangle().fill(RGB(0xC7281C).color).frame(width: 5).position(x: 2.5, y: g.size.height / 2)
                }
            }
        case .petals:
            GeometryReader { g in
                let w = g.size.width, h = g.size.height
                ForEach(0..<7, id: \.self) { i in
                    let p: [(Double, Double, Double, Double)] = [(0.93, 0.08, 20, 26), (0.8, 0.02, 60, 18), (0.98, 0.3, -20, 16),
                                                                 (0.06, 0.95, 35, 24), (0.2, 1.0, 80, 17), (0.62, 0.97, 10, 13), (0.88, 0.8, 130, 12)]
                    let q = p[i]
                    Petal().fill(RGB(0xF08FAE, 0.28).color).frame(width: q.3, height: q.3 * 1.35)
                        .rotationEffect(.degrees(q.2)).position(x: w * q.0, y: h * q.1)
                }
            }
        case .hills:
            Canvas { ctx, size in
                for (i, base) in [0.80, 0.90].enumerated() {
                    var p = Path(); p.move(to: CGPoint(x: 0, y: size.height))
                    for x in stride(from: 0, through: size.width + 4, by: 4) {
                        let y = size.height * base + sin(x / 47 + Double(i) * 2) * 7 + sin(x / 19 + Double(i)) * 2.5
                        p.addLine(to: CGPoint(x: x, y: y))
                    }
                    p.addLine(to: CGPoint(x: size.width + 4, y: size.height)); p.closeSubpath()
                    ctx.fill(p, with: .color(RGB(0x0A1810, 0.32).color))
                }
            }
        case .horizon:
            Canvas { ctx, size in
                let top = size.height * 0.74
                ctx.fill(Path(CGRect(x: 0, y: top, width: size.width, height: size.height - top)), with: .color(RGB(0x14062E, 0.55).color))
                var p = Path()
                for i in 0...7 {
                    let y = top + (size.height - top) * pow(Double(i) / 7, 1.8)
                    p.move(to: .init(x: 0, y: y)); p.addLine(to: .init(x: size.width, y: y))
                }
                let mid = size.width / 2
                for i in -14...14 {
                    p.move(to: .init(x: mid + Double(i) * 14, y: top)); p.addLine(to: .init(x: mid + Double(i) * 46, y: size.height))
                }
                ctx.stroke(p, with: .color(RGB(0xFF4FC4, 0.26).color), lineWidth: 0.8)
            }
        }
    }
}

private struct Petal: Shape {
    func path(in r: CGRect) -> Path {
        Path { p in
            p.move(to: CGPoint(x: r.midX, y: r.maxY))
            p.addCurve(to: CGPoint(x: r.midX, y: r.minY + r.height * 0.1), control1: CGPoint(x: r.minX - r.width * 0.2, y: r.midY), control2: CGPoint(x: r.minX + r.width * 0.2, y: r.minY))
            p.addCurve(to: CGPoint(x: r.midX, y: r.maxY), control1: CGPoint(x: r.maxX - r.width * 0.2, y: r.minY), control2: CGPoint(x: r.maxX + r.width * 0.2, y: r.midY))
        }
    }
}

struct SeededRandom: RandomNumberGenerator {
    var state: UInt64
    init(seed: UInt64) { state = seed }
    mutating func next() -> UInt64 {
        state &+= 0x9E3779B97F4A7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9
        z = (z ^ (z >> 27)) &* 0x94D049BB133111EB
        return z ^ (z >> 31)
    }
}
