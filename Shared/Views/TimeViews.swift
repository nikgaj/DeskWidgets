import SwiftUI

struct DigitalClockView: View {
    @Environment(\.theme) var t
    @Environment(\.fmt) var fmt
    var c: Ctx

    var body: some View {
        if c.options.stacked { stacked } else if c.size == .small { small } else { medium }
    }

    /// WidgetKit cannot run code each second, but the system timer text can tick.
    /// Anchored at the start of the 12- or 24-hour cycle it reads as a clock.
    @ViewBuilder private func time(_ size: CGFloat) -> some View {
        if c.options.seconds {
            let cal = Calendar.current
            let p = cal.dateComponents([.hour, .minute, .second], from: c.date)
            let h = fmt.uses24h ? p.hour! : (p.hour! + 11) % 12 + 1
            let start = c.date.addingTimeInterval(-Double(h * 3600 + p.minute! * 60 + p.second!))
            // Timer text drops the hour while it is zero, so it is written out.
            HStack(spacing: 0) {
                if h == 0 { Text(p.minute! < 10 ? "0:0" : "0:") }
                Text(timerInterval: start...start.addingTimeInterval(86400), countsDown: false, showsHours: true)
                    .multilineTextAlignment(.leading)
            }
            .font(t.number(size * 0.74))
        } else {
            Text(fmt.clock(c.date)).font(t.number(size))
        }
    }

    private var small: some View {
        VStack(alignment: .leading, spacing: 0) {
            Header(title: fmt.weekday(c.date), trailing: fmt.meridiem(c.date))
            Spacer(minLength: 0)
            time(54).lineLimit(1).minimumScaleFactor(0.4)
            Spacer(minLength: 0)
            Text(fmt.template("dMMMM", c.date)).styled(t, 14, .medium, t.accent).widgetAccentable()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var medium: some View {
        HStack(alignment: .lastTextBaseline, spacing: 14) {
            time(108).lineLimit(1).minimumScaleFactor(0.4).layoutPriority(1)
            VStack(alignment: .leading, spacing: 2) {
                if let m = fmt.meridiem(c.date) { Text(m).styled(t, 14, .semibold, t.ink2) }
                Text(fmt.shortWeekday(c.date)).styled(t, 20, .semibold, t.accent).widgetAccentable()
                Text(fmt.template("dMMM", c.date)).styled(t, 14, .medium, t.ink2)
            }
            .fixedSize()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var stacked: some View {
        let s: CGFloat = 74
        return HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: -14) {
                Text(fmt.hourDigits(c.date)).font(t.number(s))
                Text(fmt.minuteDigits(c.date)).font(t.number(s)).foregroundStyle(t.accent.color).widgetAccentable()
            }
            .minimumScaleFactor(0.5)
            if c.size == .medium {
                Spacer()
                VStack(alignment: .trailing, spacing: 3) {
                    Text(fmt.weekday(c.date)).styled(t, 22, .semibold)
                    Text(fmt.template("dMMMM", c.date)).styled(t, 15, .medium, t.ink2)
                    if let m = fmt.meridiem(c.date) { Text(m).styled(t, 15, .medium, t.ink2) }
                }
                .minimumScaleFactor(0.6)
            }
        }
        .lineLimit(1)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: c.size == .small ? .center : .leading)
    }
}

// MARK: Analog

struct Dial: View {
    @Environment(\.theme) var t
    var date: Date
    var zone: TimeZone = .current
    var face: ClockFace
    var compact = false

    var body: some View {
        GeometryReader { g in
            let s = min(g.size.width, g.size.height), r = s / 2
            var cal = Calendar(identifier: .gregorian)
            let p = { () -> DateComponents in cal.timeZone = zone; return cal.dateComponents([.hour, .minute], from: date) }()
            let minute = Double(p.minute ?? 0), hour = Double((p.hour ?? 0) % 12) + minute / 60
            ZStack {
                if compact { Circle().fill(t.tile) }
                marks(r)
                hand(length: r * 0.5, width: max(2, r * (compact ? 0.09 : 0.075)), angle: hour * 30, color: t.ink)
                hand(length: r * (compact ? 0.76 : 0.8), width: max(1.5, r * (compact ? 0.06 : 0.045)), angle: minute * 6, color: compact ? t.ink : t.accent)
                Circle().fill(t.accent.color).frame(width: r * 0.12).widgetAccentable()
            }
            .frame(width: s, height: s)
            .position(x: g.size.width / 2, y: g.size.height / 2)
        }
        .aspectRatio(1, contentMode: .fit)
    }

    private func hand(length: CGFloat, width: CGFloat, angle: Double, color: RGB) -> some View {
        RoundedRectangle(cornerRadius: t.corner == 0 ? 0 : width / 2).fill(color.color)
            .frame(width: width, height: length + width)
            .offset(y: -(length - width) / 2)
            .rotationEffect(.degrees(angle))
    }

    @ViewBuilder private func marks(_ r: CGFloat) -> some View {
        let small = compact || face == .minimal
        ForEach(0..<(small ? 12 : 60), id: \.self) { i in
            let hour = small || i % 5 == 0
            let isNumber = face == .numerals && !compact && hour
            if !isNumber {
                Rectangle().fill((hour ? t.ink : t.ink2).color.opacity(small && i % 3 != 0 ? 0.35 : hour ? 1 : 0.5))
                    .frame(width: hour ? max(1, r * 0.025) : 1, height: hour ? r * 0.1 : r * 0.05)
                    .offset(y: -r + (hour ? r * 0.05 : r * 0.025) + (compact ? r * 0.08 : 0))
                    .rotationEffect(.degrees(Double(i) * (small ? 30 : 6)))
            }
        }
        if face == .numerals && !compact {
            ForEach(1..<13, id: \.self) { h in
                let a = Double(h) * .pi / 6
                Text("\(h)").font(t.font(r * 0.2, .semibold))
                    .offset(x: sin(a) * r * 0.87, y: -cos(a) * r * 0.87)
            }
        }
    }
}

struct AnalogClockView: View {
    @Environment(\.theme) var t
    @Environment(\.fmt) var fmt
    var c: Ctx
    var body: some View {
        if c.size == .small {
            Dial(date: c.date, face: c.options.face).padding(-4)
        } else {
            VStack(spacing: 12) {
                Dial(date: c.date, face: c.options.face)
                HStack {
                    Text(fmt.weekday(c.date)).styled(t, 15, .semibold)
                    Spacer()
                    Text(fmt.template("dMMMMyyyy", c.date)).styled(t, 15, .regular, t.ink2)
                }
                .lineLimit(1).minimumScaleFactor(0.7)
            }
        }
    }
}

struct WorldClockView: View {
    @Environment(\.theme) var t
    var c: Ctx

    static func offset(_ zone: TimeZone, at date: Date, home: TimeZone = .current) -> String {
        let mins = (zone.secondsFromGMT(for: date) - home.secondsFromGMT(for: date)) / 60
        if mins == 0 { return "Same time" }
        let h = abs(mins) / 60, m = abs(mins) % 60
        return (mins > 0 ? "+" : "−") + "\(h)" + (m > 0 ? String(format: ":%02d", m) : "") + "h"
    }

    static func dayName(_ zone: TimeZone, at date: Date) -> String {
        var a = Calendar(identifier: .gregorian), b = a
        a.timeZone = .current; b.timeZone = zone
        let x = DayKey.make(date, calendar: a), y = DayKey.make(date, calendar: b)
        return x == y ? "Today" : y > x ? "Tomorrow" : "Yesterday"
    }

    private func isDay(_ z: TimeZone) -> Bool {
        var cal = Calendar(identifier: .gregorian); cal.timeZone = z
        return (6..<18).contains(cal.component(.hour, from: c.date))
    }

    var body: some View {
        let cities = c.data.settings.worldCities
        if cities.isEmpty {
            Notice(symbol: "globe", title: "No cities", message: "Add some in DeskWidgets.")
        } else if c.size == .medium {
            HStack(alignment: .top, spacing: 12) {
                ForEach(cities.prefix(4)) { city in
                    let f = Fmt(settings: c.data.settings, zone: city.zone)
                    VStack(spacing: 3) {
                        Dial(date: c.date, zone: city.zone, face: .minimal, compact: true).frame(height: 66).padding(.bottom, 4)
                        Text(city.name).styled(t, 12, .semibold)
                        Text(f.time(c.date)).font(t.font(12, .medium).monospacedDigit()).foregroundStyle(t.accent.color)
                        Text(Self.offset(city.zone, at: c.date)).styled(t, 11, .regular, t.ink2)
                    }
                    .lineLimit(1).minimumScaleFactor(0.65)
                    .frame(maxWidth: .infinity)
                }
            }
            .frame(maxHeight: .infinity)
        } else {
            VStack(alignment: .leading, spacing: 0) {
                Header(title: "World Clock", symbol: "globe")
                ForEach(cities.prefix(6)) { city in
                    let f = Fmt(settings: c.data.settings, zone: city.zone)
                    Spacer(minLength: 0)
                    HStack(spacing: 10) {
                        Image(systemName: isDay(city.zone) ? "sun.max.fill" : "moon.fill").font(.system(size: 13))
                            .foregroundStyle((isDay(city.zone) ? t.accent : t.ink2).color).frame(width: 18)
                        VStack(alignment: .leading, spacing: 1) {
                            Text(city.name).styled(t, 15, .semibold)
                            Text("\(Self.dayName(city.zone, at: c.date)), \(Self.offset(city.zone, at: c.date))").styled(t, 11, .regular, t.ink2)
                        }
                        Spacer()
                        Text(f.time(c.date)).font(t.number(25))
                    }
                    .lineLimit(1).minimumScaleFactor(0.6)
                }
                Spacer(minLength: 0)
            }
        }
    }
}

struct WordClockView: View {
    @Environment(\.theme) var t
    var c: Ctx
    var body: some View {
        let p = Calendar.current.dateComponents([.hour, .minute], from: c.date)
        let lit = WordClock.lit(hour: p.hour!, minute: p.minute!)
        let fs: CGFloat = c.size == .small ? 11.5 : 24
        VStack(spacing: 0) {
            ForEach(0..<10, id: \.self) { row in
                HStack(spacing: 0) {
                    ForEach(Array(WordClock.grid[row].enumerated()), id: \.offset) { col, ch in
                        let on = lit.contains(row * 11 + col)
                        Text(String(ch)).font(t.font(fs, on ? .bold : .regular).width(.standard))
                            .foregroundStyle(on ? t.accent.color : t.ink.color.opacity(0.22))
                            .widgetAccentable(on)
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                    }
                }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(WordClock.phrase(hour: p.hour!, minute: p.minute!).lowercased())
    }
}

// MARK: Calendar

struct DateView: View {
    @Environment(\.theme) var t
    @Environment(\.fmt) var fmt
    var c: Ctx
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(fmt.weekday(c.date)).styled(t, 17, .semibold, t.accent).widgetAccentable()
            Text(fmt.day(c.date)).font(t.number(92)).padding(.vertical, -14)
                .frame(maxHeight: .infinity, alignment: .leading)
            HStack {
                Text(fmt.month(c.date)).styled(t, 14, .semibold)
                Spacer()
                Text("Week \(Calendar.current.component(.weekOfYear, from: c.date))").styled(t, 11, .medium, t.ink2)
            }
        }
        .lineLimit(1).minimumScaleFactor(0.6)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct MonthGridView: View {
    @Environment(\.theme) var t
    var date: Date
    var fontSize: CGFloat = 11
    var events: [EventItem] = []

    var body: some View {
        let g = MonthGrid(containing: date)
        let cal = Calendar.current
        VStack(spacing: 0) {
            HStack(spacing: 0) {
                ForEach(0..<7, id: \.self) { i in
                    Text(g.weekdaySymbols[i]).styled(t, fontSize * 0.88, .semibold, t.ink2).frame(maxWidth: .infinity)
                }
            }
            ForEach(g.weeks, id: \.first) { week in
                HStack(spacing: 0) {
                    ForEach(week, id: \.self) { day in
                        let today = cal.isDate(day, inSameDayAs: date), inside = g.inMonth(day)
                        let marked = fontSize > 12 && events.contains { $0.start < day.addingTimeInterval(86400) && $0.end > day }
                        Text("\(cal.component(.day, from: day))")
                            .font(t.font(fontSize, today ? .bold : .medium).width(.standard).monospacedDigit())
                            .foregroundStyle(today && !t.isMono ? t.background.last!.color : t.ink.color.opacity(inside ? (cal.isDateInWeekend(day) ? 0.68 : 1) : 0.25))
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                            .background {
                                if today {
                                    RoundedRectangle(cornerRadius: t.corner == 0 ? 0 : 50)
                                        .fill(t.isMono ? t.ink.color.opacity(0.3) : t.accent.color)
                                        .frame(width: fontSize * 1.95, height: fontSize * 1.75)
                                }
                            }
                            .overlay {
                                if marked && !today { Circle().fill(t.accent.color).frame(width: 4, height: 4).offset(y: fontSize * 0.95) }
                            }
                    }
                }
            }
        }
        .lineLimit(1)
    }
}

struct MonthView: View {
    @Environment(\.theme) var t
    @Environment(\.fmt) var fmt
    var c: Ctx

    var body: some View {
        switch c.size {
        case .small:
            VStack(alignment: .leading, spacing: 5) {
                Text(fmt.month(c.date)).styled(t, 13, .bold, t.accent).widgetAccentable()
                MonthGridView(date: c.date)
            }
        case .medium:
            HStack(spacing: 18) {
                VStack(alignment: .leading, spacing: 5) {
                    Text(fmt.month(c.date)).styled(t, 13, .bold, t.accent).widgetAccentable()
                    MonthGridView(date: c.date)
                }
                .frame(width: 148)
                VStack(alignment: .leading, spacing: 8) {
                    Header(title: "Next")
                    FeedView(feed: c.data.events, what: "events") { list in
                        let next = list.filter { $0.end > c.date }
                        if next.isEmpty { Text("Nothing in the next two weeks.").styled(t, 12, .regular, t.ink2) }
                        ForEach(next.prefix(3)) { EventRow(event: $0, now: c.date, compact: true) }
                    }
                    Spacer(minLength: 0)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        default:
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .firstTextBaseline) {
                    Text(fmt.month(c.date)).styled(t, 25, t.display == .thin || t.display == .light ? .regular : .bold)
                    Spacer()
                    Text(fmt.year(c.date)).styled(t, 17, .regular, t.ink2)
                }
                MonthGridView(date: c.date, fontSize: 16, events: c.data.events.value ?? [])
            }
        }
    }
}

struct WeekView: View {
    @Environment(\.theme) var t
    @Environment(\.fmt) var fmt
    var c: Ctx
    var body: some View {
        let cal = Calendar.current
        let start = DataLoader.weekStart(c.date)
        let events = c.data.events.value
        VStack(alignment: .leading, spacing: 10) {
            Header(title: fmt.template("MMMMyyyy", c.date), symbol: "calendar", trailing: "Week \(cal.component(.weekOfYear, from: c.date))")
            HStack(spacing: 6) {
                ForEach(0..<7, id: \.self) { i in
                    let day = cal.date(byAdding: .day, value: i, to: start)!
                    let today = cal.isDate(day, inSameDayAs: c.date)
                    let fg = today && !t.isMono ? t.background.last!.color : t.ink.color
                    let count = events?.filter { $0.start < day.addingTimeInterval(86400) && $0.end > day }.count ?? 0
                    VStack(spacing: 5) {
                        Text(fmt.shortWeekday(day)).font(t.font(11, .medium)).opacity(today ? 1 : 0.72)
                        Text(fmt.day(day)).font(t.number(22))
                        HStack(spacing: 2.5) {
                            ForEach(0..<min(3, count), id: \.self) { _ in Circle().frame(width: 4, height: 4) }
                        }
                        .frame(height: 5)
                    }
                    .foregroundStyle(fg)
                    .lineLimit(1).minimumScaleFactor(0.6)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(today ? (t.isMono ? t.ink.color.opacity(0.28) : t.accent.color) : t.tile, in: RoundedRectangle(cornerRadius: t.corner))
                }
            }
            if events == nil { Text("Allow Calendar in DeskWidgets to see event dots.").styled(t, 10, .regular, t.ink2) }
        }
    }
}

struct EventRow: View {
    @Environment(\.theme) var t
    @Environment(\.fmt) var fmt
    var event: EventItem
    var now: Date
    var compact = false

    static func when(_ e: EventItem, now: Date, fmt: Fmt) -> String {
        let cal = Calendar.current
        if e.start <= now && e.end > now { return e.allDay ? "Today" : "Now, until \(fmt.time(e.end))" }
        let day = cal.isDateInToday(e.start) || cal.isDate(e.start, inSameDayAs: now) ? ""
            : cal.isDate(e.start, inSameDayAs: cal.date(byAdding: .day, value: 1, to: now)!) ? "Tomorrow" : fmt.template("EEEd", e.start)
        if e.allDay { return day.isEmpty ? "Today" : day }
        return day.isEmpty ? fmt.time(e.start) : "\(day), \(fmt.time(e.start))"
    }

    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            RoundedRectangle(cornerRadius: t.corner == 0 ? 0 : 2).fill(t.isMono ? t.ink.color : RGB(event.color).color).frame(width: 3.5)
            VStack(alignment: .leading, spacing: 1) {
                Text(event.title).styled(t, compact ? 12 : 13.5, .semibold)
                Text(Self.when(event, now: now, fmt: fmt) + (compact ? "" : event.location.map { "  ·  " + $0 } ?? ""))
                    .styled(t, 11, .regular, t.ink2)
            }
            .lineLimit(1)
            Spacer(minLength: 0)
        }
        .fixedSize(horizontal: false, vertical: true)
    }
}

struct AgendaView: View {
    @Environment(\.theme) var t
    @Environment(\.fmt) var fmt
    var c: Ctx
    var body: some View {
        FeedView(feed: c.data.events, what: "events") { list in
            let next = list.filter { $0.end > c.date }
            if next.isEmpty {
                Notice(symbol: "calendar", title: "All clear", message: "No events in the next two weeks.")
            } else if c.size == .small {
                let e = next[0]
                VStack(alignment: .leading, spacing: 4) {
                    Header(title: "Up next", symbol: "calendar")
                    Spacer(minLength: 0)
                    RoundedRectangle(cornerRadius: 2).fill(t.isMono ? t.ink.color : RGB(e.color).color).frame(width: 26, height: 4)
                    Text(e.title).styled(t, 17, .semibold).lineLimit(3).minimumScaleFactor(0.8)
                    Text(EventRow.when(e, now: c.date, fmt: fmt)).styled(t, 12, .medium, t.accent).lineLimit(1).widgetAccentable()
                    if let l = e.location { Text(l).styled(t, 11, .regular, t.ink2).lineLimit(1) }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            } else {
                VStack(alignment: .leading, spacing: c.size == .medium ? 8 : 12) {
                    Header(title: "Up next", symbol: "calendar", trailing: fmt.template("EEEdMMM", c.date))
                    ForEach(next.prefix(c.size == .medium ? 3 : 7)) { EventRow(event: $0, now: c.date) }
                    Spacer(minLength: 0)
                    StaleTag(date: c.data.events.staleDate)
                }
            }
        }
    }
}

struct RemindersView: View {
    @Environment(\.theme) var t
    @Environment(\.fmt) var fmt
    var c: Ctx

    private func due(_ r: ReminderItem) -> (String, Bool)? {
        guard let d = r.due else { return nil }
        let cal = Calendar.current
        let late = r.hasTime ? d < c.date : d < cal.startOfDay(for: c.date)
        if cal.isDate(d, inSameDayAs: c.date) { return (r.hasTime ? fmt.time(d) : "Today", late) }
        return (fmt.template("EEEdMMM", d), late)
    }

    var body: some View {
        FeedView(feed: c.data.reminders, what: "reminders", access: "Reminders") { list in
            if list.isEmpty {
                Notice(symbol: "checkmark.circle", title: "Nothing open", message: "Every reminder is done.")
            } else {
                VStack(alignment: .leading, spacing: c.size == .large ? 11 : 7) {
                    Header(title: "Reminders", symbol: "checklist", trailing: "\(list.count)")
                    ForEach(list.prefix(c.size == .large ? 9 : c.data.reminders.staleDate == nil ? 5 : 4)) { r in
                        Button(intent: CompleteReminderIntent(r.id)) {
                            HStack(spacing: 8) {
                                Tick(done: false, color: t.isMono ? nil : RGB(r.color))
                                Text(r.title).styled(t, 13, r.priority == 1 ? .bold : .medium).lineLimit(1)
                                Spacer(minLength: 0)
                                if c.size != .small, let (text, late) = due(r) {
                                    Text(text).styled(t, 11, .medium, late ? t.bad : t.ink2).lineLimit(1).fixedSize()
                                }
                            }
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                    Spacer(minLength: 0)
                    StaleTag(date: c.data.reminders.staleDate)
                }
            }
        }
    }
}
