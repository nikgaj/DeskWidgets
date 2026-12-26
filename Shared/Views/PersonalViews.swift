import AppKit
import SwiftUI
import WidgetKit

struct TodoRow: View {
    @Environment(\.theme) var t
    var item: TodoItem
    var size: CGFloat = 13
    var body: some View {
        Button(intent: ToggleTodoIntent(item.id)) {
            HStack(spacing: 8) {
                Tick(done: item.done, color: item.important && !item.done ? t.accent : nil)
                Text(item.title).styled(t, size, item.important ? .bold : .medium, item.done ? t.ink2 : t.ink)
                    .strikethrough(item.done).lineLimit(1)
                Spacer(minLength: 0)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(item.title).accessibilityValue(item.done ? "Done" : "Not done")
    }
}

extension Array where Element == TodoItem {
    /// Open items first (important on top), then what was finished today.
    func forWidget(now: Date) -> [TodoItem] {
        let open = filter { !$0.done }.enumerated().sorted { ($0.element.important ? 0 : 1, $0.offset) < ($1.element.important ? 0 : 1, $1.offset) }.map(\.element)
        return open + filter { $0.done && $0.completedAt.map { Calendar.current.isDate($0, inSameDayAs: now) } == true }
    }
}

struct TodoView: View {
    @Environment(\.theme) var t
    var c: Ctx
    var body: some View {
        let items = c.data.todos.forWidget(now: c.date), open = items.filter { !$0.done }.count
        if items.isEmpty {
            Notice(symbol: "checkmark.circle", title: "Nothing to do", message: "Add items in DeskWidgets.")
        } else {
            VStack(alignment: .leading, spacing: c.size == .large ? 12 : 7) {
                Header(title: "To-do", symbol: "checkmark.circle", trailing: open == 0 ? "All done" : "\(open) open")
                ForEach(items.prefix(c.size == .large ? 10 : 5)) { TodoRow(item: $0, size: c.size == .large ? 14.5 : 13) }
                Spacer(minLength: 0)
            }
        }
    }
}

struct NoteView: View {
    @Environment(\.theme) var t
    var c: Ctx
    var body: some View {
        if let n = c.data.notes.first(where: { $0.id.uuidString == c.options.itemID }) ?? c.data.notes.first {
            VStack(alignment: .leading, spacing: 5) {
                if !n.title.isEmpty { Text(n.title).styled(t, c.size == .large ? 20 : 15, .bold, t.accent).lineLimit(1).widgetAccentable() }
                Text(n.body.isEmpty ? "Empty note" : n.body).styled(t, c.size == .large ? 16 : 13, .regular, n.body.isEmpty ? t.ink2 : t.ink).lineSpacing(3)
                Spacer(minLength: 0)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        } else {
            Notice(symbol: "note.text", title: "No notes", message: "Write one in DeskWidgets.")
        }
    }
}

struct HabitsView: View {
    @Environment(\.theme) var t
    @Environment(\.fmt) var fmt
    var c: Ctx

    private func day(_ back: Int) -> Date { Calendar.current.date(byAdding: .day, value: -back, to: c.date)! }

    var body: some View {
        let list = c.data.habits
        if list.isEmpty {
            Notice(symbol: "flame.fill", title: "No habits", message: "Add one in DeskWidgets.")
        } else {
            let done = list.filter { $0.isDone(on: c.date) }.count
            VStack(alignment: .leading, spacing: c.size == .large ? 14 : 8) {
                if c.size == .small {
                    Header(title: "Habits", symbol: "flame.fill", trailing: "\(done)/\(list.count)")
                } else {
                    HStack(spacing: 0) {
                        Header(title: "Habits", symbol: "flame.fill")
                        ForEach((0..<7).reversed(), id: \.self) { i in
                            Text(String(fmt.shortWeekday(day(i)).prefix(1))).styled(t, 10.5, .semibold, i == 0 ? t.accent : t.ink2).frame(width: 20)
                        }
                        Color.clear.frame(width: 34, height: 1)
                    }
                }
                ForEach(list.prefix(c.size == .large ? 8 : 5)) { h in
                    Button(intent: ToggleHabitIntent(h.id)) { row(h) }.buttonStyle(.plain)
                        .accessibilityLabel(h.name).accessibilityValue(h.isDone(on: c.date) ? "Done today" : "Not done today")
                }
                Spacer(minLength: 0)
            }
        }
    }

    private func row(_ h: Habit) -> some View {
        HStack(spacing: 8) {
            Image(systemName: h.symbol).font(.system(size: 12, weight: .semibold)).foregroundStyle(t.accent.color).frame(width: 17)
            Text(h.name).styled(t, c.size == .large ? 14.5 : 13, .medium).lineLimit(1)
            Spacer(minLength: 0)
            if c.size == .small {
                Tick(done: h.isDone(on: c.date))
            } else {
                HStack(spacing: 0) {
                    ForEach((0..<7).reversed(), id: \.self) { i in
                        let on = h.isDone(on: day(i))
                        RoundedRectangle(cornerRadius: t.corner == 0 ? 0 : 4)
                            .fill(on ? t.accent.color.opacity(i == 0 ? 1 : 0.75) : t.tile)
                            .overlay { if i == 0 && !on { RoundedRectangle(cornerRadius: t.corner == 0 ? 0 : 4).strokeBorder(t.accent.color, lineWidth: 1.5) } }
                            .frame(width: 15, height: 15).frame(width: 20)
                    }
                }
                Text("\(h.streak(asOf: c.date))").font(t.font(13, .bold).monospacedDigit()).frame(width: 26, alignment: .trailing)
            }
        }
        .contentShape(Rectangle())
    }
}

struct WaterView: View {
    @Environment(\.theme) var t
    var c: Ctx

    private struct Wave: Shape {
        var level: Double
        func path(in r: CGRect) -> Path {
            Path { p in
                let y = r.maxY - r.height * level
                p.move(to: CGPoint(x: r.minX, y: r.maxY))
                for x in stride(from: r.minX, through: r.maxX + 2, by: 2) { p.addLine(to: CGPoint(x: x, y: y + sin(x / 20) * 3)) }
                p.addLine(to: CGPoint(x: r.maxX + 2, y: r.maxY)); p.closeSubpath()
            }
        }
    }

    var body: some View {
        let n = c.data.water.count(on: c.date), goal = max(1, c.data.settings.waterGoal)
        VStack(alignment: .leading, spacing: 0) {
            Header(title: "Water", symbol: "drop.fill", trailing: n >= goal ? "Goal met" : nil)
            Spacer(minLength: 0)
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text("\(n)").font(t.number(50))
                Text("of \(goal)").styled(t, 15, .medium, t.ink2)
            }
            .lineLimit(1)
            Spacer(minLength: 0)
            HStack(spacing: 8) {
                GlyphButton(symbol: "minus", label: "Remove a glass", intent: WaterIntent(-1), size: 32)
                GlyphButton(symbol: "plus", label: "Add a glass", intent: WaterIntent(1), prominent: true, size: 32)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .background { Wave(level: min(1, Double(n) / Double(goal)) * 0.96).fill(t.accent.color.opacity(0.2)).padding(-16) }
    }
}

struct CounterView: View {
    @Environment(\.theme) var t
    var c: Ctx
    var body: some View {
        if let k = c.data.counters.first(where: { $0.id.uuidString == c.options.itemID }) ?? c.data.counters.first {
            VStack(alignment: .leading, spacing: 0) {
                Text(k.name).styled(t, 13, .semibold, t.ink2).lineLimit(1)
                Spacer(minLength: 0)
                Text("\(k.value)").font(t.number(58)).lineLimit(1).minimumScaleFactor(0.4)
                Spacer(minLength: 0)
                HStack(spacing: 8) {
                    GlyphButton(symbol: "minus", label: "Decrease", intent: CounterIntent(k.id, -1), size: 32)
                    GlyphButton(symbol: "plus", label: "Increase", intent: CounterIntent(k.id, 1), prominent: true, size: 32)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        } else {
            Notice(symbol: "plusminus", title: "No counters", message: "Add one in DeskWidgets.")
        }
    }
}

struct QuoteView: View {
    @Environment(\.theme) var t
    var c: Ctx
    var body: some View {
        let q = Library.pick(Library.quotes, on: c.date)
        let big: CGFloat = c.size == .small ? 15 : c.size == .medium ? 21 : 32
        VStack(alignment: .leading, spacing: 8) {
            Text("“\(q.text)”").styled(t, big, t.font == .serif ? .regular : .medium)
                .lineSpacing(2).minimumScaleFactor(0.5).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: c.size == .large ? .leading : .topLeading)
            VStack(alignment: .leading, spacing: 1) {
                Text(q.author).styled(t, c.size == .large ? 15 : 12, .semibold, t.accent).widgetAccentable()
                if c.size != .small { Text(q.source).styled(t, c.size == .large ? 13 : 11, .regular, t.ink2) }
            }
            .lineLimit(1).minimumScaleFactor(0.7)
        }
    }
}

struct WordView: View {
    @Environment(\.theme) var t
    var c: Ctx
    var body: some View {
        let w = Library.pick(Library.words, on: c.date)
        VStack(alignment: .leading, spacing: 3) {
            Text(w.kind).styled(t, 11.5, .medium, t.ink2)
            Text(w.word).styled(t, c.size == .small ? 23 : 38, .bold, t.accent).lineLimit(1).minimumScaleFactor(0.5).widgetAccentable()
            Spacer(minLength: 0)
            Text(w.meaning).styled(t, c.size == .small ? 13 : 16, .regular).lineSpacing(2).minimumScaleFactor(0.75)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}

struct PhotoView: View {
    @Environment(\.theme) var t
    var c: Ctx
    var body: some View {
        let list = c.data.photos
        if let p = list.first(where: { $0.id.uuidString == c.options.itemID }) ?? (list.isEmpty ? nil : Library.pick(list, on: c.date)) {
            if let image = NSImage(contentsOf: Store.shared.mediaURL(p.file)) {
                GeometryReader { g in
                    Image(nsImage: image).resizable().widgetAccentedRenderingMode(.fullColor).scaledToFill()
                        .frame(width: g.size.width, height: g.size.height).clipped()
                }
                .overlay(alignment: .bottomLeading) {
                    if !p.caption.isEmpty {
                        Text(p.caption).font(t.font(c.size == .small ? 12 : 15, .semibold)).foregroundStyle(.white).lineLimit(2)
                            .padding(14).frame(maxWidth: .infinity, alignment: .leading)
                            .background(LinearGradient(colors: [.clear, .black.opacity(0.6)], startPoint: .top, endPoint: .bottom))
                    }
                }
                .accessibilityLabel(p.caption.isEmpty ? "Photo" : p.caption)
            } else {
                Notice(symbol: "photo.badge.exclamationmark", title: "Photo missing", message: "Add it again in DeskWidgets.").padding(16)
            }
        } else {
            Notice(symbol: "photo.fill", title: "No photos", message: "Choose some in DeskWidgets.").padding(16)
        }
    }
}

struct LauncherView: View {
    @Environment(\.theme) var t
    var c: Ctx

    static func url(_ a: LauncherApp) -> URL {
        var u = URLComponents(); u.scheme = "deskwidgets"; u.host = "launch"
        u.queryItems = [.init(name: "id", value: a.bundleID)]
        return u.url!
    }

    private func icon(_ a: LauncherApp) -> some View {
        Group {
            if let i = NSImage(contentsOf: Store.shared.mediaURL(a.iconFile)) {
                Image(nsImage: i).resizable().widgetAccentedRenderingMode(.fullColor)
            } else { Image(systemName: "app.dashed").resizable().foregroundStyle(t.ink2.color) }
        }
        .scaledToFit()
    }

    var body: some View {
        let apps = c.data.launcher
        if apps.isEmpty {
            Notice(symbol: "square.grid.2x2.fill", title: "No apps", message: "Choose some in DeskWidgets.")
        } else if c.size == .small {
            // Small widgets have one tap target, so this shows one app.
            let a = apps.first { $0.id == c.options.itemID } ?? apps[0]
            VStack(spacing: 8) {
                icon(a).frame(maxHeight: .infinity)
                Text(a.name).styled(t, 14, .semibold).lineLimit(1)
            }
            .frame(maxWidth: .infinity)
            .widgetURL(Self.url(a))
        } else {
            let shown = Array(apps.prefix(8)), cols = shown.count > 5 ? 4 : max(3, shown.count)
            Grid(horizontalSpacing: 10, verticalSpacing: 8) {
                ForEach(0..<((shown.count + cols - 1) / cols), id: \.self) { r in
                    GridRow {
                        ForEach(0..<cols, id: \.self) { i in
                            if let a = shown[safe: r * cols + i] {
                                Link(destination: Self.url(a)) {
                                    VStack(spacing: 3) {
                                        icon(a).frame(maxHeight: .infinity)
                                        Text(a.name).styled(t, 10.5, .medium).lineLimit(1)
                                    }
                                    .frame(maxWidth: .infinity)
                                }
                            } else { Color.clear }
                        }
                    }
                }
            }
        }
    }
}

struct ChanceView: View {
    @Environment(\.theme) var t
    var c: Ctx
    var body: some View {
        let d = c.data.decision
        VStack(spacing: 10) {
            Button(intent: ChanceIntent(dice: true)) {
                line(d.dice == 0 ? "Roll" : "Rolled \(d.dice)", "Tap the dice") {
                    Image(systemName: d.dice == 0 ? "dice" : "die.face.\(d.dice).fill").font(.system(size: 42)).foregroundStyle(t.accent.color).widgetAccentable()
                }
            }
            Rectangle().fill(t.track).frame(height: 1)
            Button(intent: ChanceIntent(dice: false)) {
                line(d.coinHeads.map { $0 ? "Heads" : "Tails" } ?? "Flip", "Tap the coin") {
                    ZStack {
                        Circle().fill(t.accent2.color.opacity(t.isMono ? 0.3 : 1))
                        Circle().strokeBorder(t.background.last!.color.opacity(0.4), lineWidth: 1.5).padding(3)
                        Text(d.coinHeads.map { $0 ? "H" : "T" } ?? "?").font(t.font(19, .bold)).foregroundStyle(t.isMono ? t.ink.color : t.background.last!.color)
                    }
                    .frame(width: 42, height: 42)
                }
            }
        }
        .buttonStyle(.plain)
        .frame(maxHeight: .infinity)
    }

    private func line<I: View>(_ a: String, _ b: String, @ViewBuilder icon: () -> I) -> some View {
        HStack(spacing: 11) {
            icon().frame(width: 46, height: 46)
            VStack(alignment: .leading, spacing: 1) {
                Text(a).styled(t, 15, .semibold)
                Text(b).styled(t, 10.5, .regular, t.ink2)
            }
            .lineLimit(1).minimumScaleFactor(0.7)
            Spacer(minLength: 0)
        }
        .contentShape(Rectangle())
    }
}

struct RatesView: View {
    @Environment(\.theme) var t
    @Environment(\.fmt) var fmt
    var c: Ctx

    private func day(_ key: String) -> String {
        (try? Date(key + "T12:00:00Z", strategy: .iso8601)).map { fmt.template("dMMM", $0) } ?? key
    }

    static func format(_ v: Double) -> String { v >= 20 ? String(format: "%.2f", v) : String(format: "%.4f", v) }

    var body: some View {
        FeedView(feed: c.data.rates, what: "rates", setup: ("Pick currencies", "Choose them in DeskWidgets.")) { r in
            let codes = c.data.settings.currencies.filter { !r.series($0).isEmpty }
            VStack(alignment: .leading, spacing: c.size == .small ? 7 : 8) {
                Header(title: "1 \(r.base)", symbol: "arrow.left.arrow.right", trailing: c.size == .small ? nil : r.dates.last.map { "ECB, \(day($0))" })
                ForEach(codes.prefix(4), id: \.self) { code in
                    let s = r.series(code), last = s.last ?? 0, change = s.first.map { $0 > 0 ? (last / $0 - 1) * 100 : 0 } ?? 0
                    HStack(spacing: 12) {
                        Text(code).styled(t, 12.5, .semibold, t.accent).frame(width: 40, alignment: .leading)
                        if c.size != .small {
                            Sparkline(values: s).stroke(t.ink.color.opacity(0.7), style: StrokeStyle(lineWidth: 1.6, lineJoin: .round)).padding(.vertical, 3)
                            Text(String(format: "%+.1f%%", change).replacingOccurrences(of: "-", with: "−")).styled(t, 11, .medium, t.ink2).frame(width: 46, alignment: .trailing)
                        } else { Spacer(minLength: 0) }
                        Text(Self.format(last)).font(t.font(14, .semibold).monospacedDigit()).frame(width: c.size == .small ? nil : 72, alignment: .trailing)
                    }
                    .lineLimit(1).minimumScaleFactor(0.7).frame(maxHeight: 24)
                }
                Spacer(minLength: 0)
                StaleTag(date: c.data.rates.staleDate)
            }
        }
    }
}

struct DashboardView: View {
    @Environment(\.theme) var t
    @Environment(\.fmt) var fmt
    var c: Ctx

    var body: some View {
        if c.size == .extraLarge {
            HStack(spacing: 28) {
                left.frame(maxWidth: .infinity)
                VStack(alignment: .leading, spacing: 18) {
                    MonthGridView(date: c.date, fontSize: 13, events: c.data.events.value ?? []).frame(height: 176)
                    todos(5)
                    Spacer(minLength: 0)
                }
                .frame(maxWidth: .infinity)
            }
        } else { left }
    }

    private var left: some View {
        VStack(alignment: .leading, spacing: 13) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 0) {
                    Text(fmt.clock(c.date)).font(t.number(62)).lineLimit(1).minimumScaleFactor(0.5)
                    Text(fmt.template("EEEEdMMMM", c.date)).styled(t, 14, .semibold, t.accent).lineLimit(1).widgetAccentable()
                }
                Spacer()
                if let b = c.data.battery {
                    Label("\(b.percent)%", systemImage: b.charging ? "battery.100percent.bolt" : "battery.75percent").styled(t, 11.5, .medium, t.ink2).fixedSize()
                }
            }
            weather
            VStack(alignment: .leading, spacing: 9) {
                Header(title: "Up next", symbol: "calendar")
                switch c.data.events {
                case .ready(let list, _):
                    let next = list.filter { $0.end > c.date }
                    if next.isEmpty { Text("No events in the next two weeks.").styled(t, 12.5, .regular, t.ink2) }
                    ForEach(next.prefix(c.size == .extraLarge ? 3 : 2)) { EventRow(event: $0, now: c.date) }
                default: Text("Allow Calendar in DeskWidgets.").styled(t, 12.5, .regular, t.ink2)
                }
            }
            if c.size == .large { todos(2) }
            Spacer(minLength: 0)
        }
    }

    @ViewBuilder private var weather: some View {
        Group {
            if let w = c.data.weather.value {
                let n = w.now(at: c.date), d = w.upcomingDays(from: c.date, count: 1).first
                HStack(spacing: 10) {
                    WeatherIcon(code: n.code, day: n.day, size: 24)
                    Text(fmt.temp(n.temp)).font(t.number(26))
                    VStack(alignment: .leading, spacing: 0) {
                        Text(WMO.text(n.code)).styled(t, 12.5, .semibold)
                        Text(c.data.place?.name ?? "").styled(t, 11, .regular, t.ink2)
                    }
                    Spacer(minLength: 0)
                    if let d { Text("\(fmt.temp(d.low)) – \(fmt.temp(d.high))").styled(t, 13, .medium, t.ink2) }
                }
            } else {
                HStack { Text(c.data.place == nil ? "Choose a city in DeskWidgets for weather." : "Weather is unavailable right now.").styled(t, 12.5, .regular, t.ink2); Spacer() }
            }
        }
        .lineLimit(1).minimumScaleFactor(0.7)
        .padding(.horizontal, 11).padding(.vertical, 9)
        .background(t.tile, in: RoundedRectangle(cornerRadius: t.corner))
    }

    private func todos(_ n: Int) -> some View {
        let items = c.data.todos.forWidget(now: c.date)
        return VStack(alignment: .leading, spacing: 8) {
            Header(title: "To-do", symbol: "checkmark.circle")
            if items.isEmpty { Text("Nothing to do.").styled(t, 12.5, .regular, t.ink2) }
            ForEach(items.prefix(n)) { TodoRow(item: $0) }
        }
    }
}
