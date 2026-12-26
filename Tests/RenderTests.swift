import SwiftUI
import XCTest

/// Draws widgets to PNG for a visual check. Runs only when DW_RENDER_DIR is set:
/// TEST_RUNNER_DW_RENDER_DIR=/some/folder xcodebuild … test
@MainActor
final class RenderTests: XCTestCase {
    private func directory() throws -> URL {
        guard let d = ProcessInfo.processInfo.environment["DW_RENDER_DIR"], !d.isEmpty else { throw XCTSkip("DW_RENDER_DIR is not set") }
        let u = URL(filePath: d)
        try FileManager.default.createDirectory(at: u, withIntermediateDirectories: true)
        return u
    }

    private func write(_ view: some View, _ url: URL) throws {
        let r = ImageRenderer(content: view); r.scale = 2
        let image = try XCTUnwrap(r.cgImage)
        try XCTUnwrap(NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:])).write(to: url)
    }

    private func sheet(_ cards: [Ctx], width: CGFloat, dark: Bool = true) -> some View {
        var rows: [[Ctx]] = [[]], x: CGFloat = 0
        for c in cards {
            if x + c.size.points.width > width { rows.append([]); x = 0 }
            rows[rows.count - 1].append(c); x += c.size.points.width + 16
        }
        return VStack(alignment: .leading, spacing: 16) {
            ForEach(rows.indices, id: \.self) { r in
                HStack(alignment: .top, spacing: 16) { ForEach(rows[r].indices, id: \.self) { WidgetPreviewCard(c: rows[r][$0]) } }
            }
        }
        .padding(20).background(Color(white: dark ? 0.35 : 0.8)).environment(\.colorScheme, dark ? .dark : .light)
    }

    private let now = Calendar.current.date(from: DateComponents(year: 2026, month: 12, day: 26, hour: 10, minute: 9))!

    private func ctx(_ k: WidgetKind, _ s: WidgetSize, _ t: ThemeID, _ d: WidgetData) -> Ctx {
        Ctx(kind: k, size: s, date: now, options: WidgetOptions(theme: t), data: d)
    }

    func testRenderCategories() throws {
        let dir = try directory(); var d = SampleData.make(now: now); d.isSample = false
        let themes: [WidgetCategory: ThemeID] = [.time: .midnight, .calendar: .paper, .weather: .aurora, .focus: .sunset, .system: .graphite, .personal: .sakura]
        for cat in WidgetCategory.allCases {
            try write(sheet(WidgetKind.of(cat).flatMap { k in k.sizes.map { ctx(k, $0, themes[cat]!, d) } }, width: 1150), dir.appending(path: "cat-\(cat).png"))
        }
    }

    func testRenderThemes() throws {
        let dir = try directory(); var d = SampleData.make(now: now); d.isSample = false
        let set: [(WidgetKind, WidgetSize)] = [(.digitalClock, .small), (.weather, .medium), (.pomodoro, .small), (.month, .small), (.habits, .medium)]
        for (i, chunk) in [Array(ThemeID.allCases[0..<5]), Array(ThemeID.allCases[5..<9]), Array(ThemeID.allCases[9...])].enumerated() {
            try write(sheet(chunk.flatMap { t in set.map { ctx($0.0, $0.1, t, d) } }, width: 1330), dir.appending(path: "themes-\(i).png"))
        }
    }

    func testRenderStates() throws {
        let dir = try directory(); var empty = WidgetData(); empty.loadedAt = now
        var cards = [WidgetKind.weather, .agenda, .reminders, .todo, .habits, .notes, .countdown, .photo, .launcher, .counter, .battery, .rates].map { ctx($0, .small, .system, empty) }
        var bad = empty; bad.weather = .failed("You're offline"); bad.events = .denied
        cards += [ctx(.weather, .medium, .system, bad), ctx(.agenda, .small, .system, bad), ctx(.dashboard, .large, .system, bad)]
        var old = SampleData.make(now: now); old.weather = .ready(old.weather.value!, asOf: now.addingTimeInterval(-20000))
        cards += [ctx(.weather, .small, .system, old), ctx(.weather, .medium, .system, old), ctx(.hourly, .medium, .system, old)]
        try write(sheet(cards, width: 1130, dark: false), dir.appending(path: "states.png"))
    }

    func testRenderVariants() throws {
        let dir = try directory(); var d = SampleData.make(now: now); d.isSample = false
        var cards: [Ctx] = []
        for t in [ThemeID.bauhaus, .terminal, .synthwave] {
            var a = ctx(.digitalClock, .small, t, d); a.options.stacked = true
            var b = a; b.size = .medium
            var s = ctx(.digitalClock, .small, t, d); s.options.seconds = true; s.date = Date()
            var f = ctx(.analogClock, .small, t, d); f.options.face = .numerals
            cards += [a, b, s, f, ctx(.quote, .medium, t, d)]
        }
        d.settings.hourStyle = .twelve; d.settings.temperature = .fahrenheit
        cards += [ctx(.digitalClock, .small, .system, d), ctx(.digitalClock, .medium, .system, d), ctx(.weather, .medium, .system, d), ctx(.worldClock, .medium, .system, d)]
        d.timer = TimerState(duration: 5400); d.timer.toggle(at: Date().addingTimeInterval(-600))
        var run = ctx(.timer, .small, .system, d); run.date = Date(); cards.append(run); run.size = .medium; cards.append(run)
        d.timer = TimerState(duration: 60, endsAt: now.addingTimeInterval(-60)); cards.append(ctx(.timer, .small, .system, d)); cards.append(ctx(.timer, .medium, .system, d))
        try write(sheet(cards, width: 1330), dir.appending(path: "variants.png"))
    }
}
