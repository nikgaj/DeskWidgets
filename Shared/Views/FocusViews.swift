import SwiftUI

/// Remaining time. Running timers use the system's self-updating text.
struct Remaining: View {
    @Environment(\.theme) var t
    var endsAt: Date?
    var seconds: TimeInterval
    var now: Date
    var size: CGFloat
    var body: some View {
        Group {
            if let end = endsAt, end > now {
                Text(timerInterval: now...end, countsDown: true, showsHours: seconds >= 3600)
            } else {
                Text(Fmt.duration(seconds))
            }
        }
        .font(t.number(size)).multilineTextAlignment(.center).lineLimit(1).minimumScaleFactor(0.5)
    }
}

struct TimerView: View {
    @Environment(\.theme) var t
    @Environment(\.fmt) var fmt
    var c: Ctx

    private func intent(_ a: TimerAction) -> TimerIntent { TimerIntent(a, slot: c.options.slot, minutes: c.options.minutes) }

    var body: some View {
        let s = c.data.timer, phase = s.phase(at: c.date)
        if c.size == .small {
            VStack(spacing: 8) {
                Ring(progress: phase == .idle ? 0 : s.progress(at: c.date), width: 7, color: phase == .finished ? t.accent2 : nil) {
                    if phase == .finished { Text("Done").styled(t, 18, .semibold) } else {
                        Remaining(endsAt: s.endsAt, seconds: s.remaining(at: c.date), now: c.date, size: 22)
                    }
                }
                .frame(maxHeight: .infinity)
                controls(phase, 27)
            }
        } else {
            HStack(spacing: 20) {
                Ring(progress: phase == .idle ? 0 : s.progress(at: c.date), width: 10, color: phase == .finished ? t.accent2 : nil) {
                    if phase == .finished { Text("Done").styled(t, 22, .semibold) } else {
                        Remaining(endsAt: s.endsAt, seconds: s.remaining(at: c.date), now: c.date, size: 29)
                    }
                }
                .frame(width: 138)
                VStack(alignment: .leading, spacing: 4) {
                    Header(title: "Timer \(c.options.slot)", symbol: "timer")
                    Spacer(minLength: 0)
                    Text(status(s, phase)).styled(t, 16, .semibold).lineLimit(2).minimumScaleFactor(0.7)
                    Text("\(Fmt.duration(s.duration)) in all").styled(t, 12, .regular, t.ink2)
                    Spacer(minLength: 0)
                    controls(phase, 34)
                }
            }
        }
    }

    private func status(_ s: TimerState, _ p: TimerState.Phase) -> String {
        switch p {
        case .idle: "Ready"
        case .paused: "Paused"
        case .running: "Ends at \(fmt.time(s.endsAt!))"
        case .finished: "Finished at \(fmt.time(s.endsAt!))"
        }
    }

    private func controls(_ p: TimerState.Phase, _ size: CGFloat) -> some View {
        HStack(spacing: 8) {
            if p == .idle { GlyphButton(symbol: "minus", label: "Shorter", intent: intent(.minus), size: size) }
            if p != .finished {
                GlyphButton(symbol: p == .running ? "pause.fill" : "play.fill", label: p == .running ? "Pause" : "Start",
                            intent: intent(.toggle), prominent: true, size: size)
            }
            if p == .idle { GlyphButton(symbol: "plus", label: "Longer", intent: intent(.plus), size: size) } else {
                GlyphButton(symbol: "arrow.counterclockwise", label: "Reset", intent: intent(.reset), prominent: p == .finished, size: size)
            }
        }
    }
}

struct StopwatchView: View {
    @Environment(\.theme) var t
    var c: Ctx

    private var face: some View {
        let s = c.data.stopwatch
        return Group {
            if let start = s.startedAt {
                Text(timerInterval: start...start.addingTimeInterval(86400 * 4), countsDown: false, showsHours: s.elapsed(at: c.date) >= 3600)
            } else { Text(Fmt.duration(s.accumulated.rounded(.down))) }
        }
        .font(t.number(44)).lineLimit(1).minimumScaleFactor(0.45)
    }

    private func controls(_ size: CGFloat) -> some View {
        let run = c.data.stopwatch.isRunning
        return HStack(spacing: 8) {
            GlyphButton(symbol: run ? "stop.fill" : "play.fill", label: run ? "Stop" : "Start", intent: StopwatchIntent(toggle: true), prominent: true, size: size)
            GlyphButton(symbol: run ? "flag.fill" : "arrow.counterclockwise", label: run ? "Lap" : "Reset", intent: StopwatchIntent(toggle: false), size: size)
        }
    }

    var body: some View {
        let s = c.data.stopwatch
        if c.size == .small {
            VStack(alignment: .leading, spacing: 0) {
                Header(title: "Stopwatch", trailing: s.laps.isEmpty ? nil : "Lap \(s.laps.count + 1)")
                Spacer(minLength: 0); face; Spacer(minLength: 0)
                controls(32)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        } else {
            HStack(spacing: 20) {
                VStack(alignment: .leading, spacing: 0) {
                    Header(title: "Stopwatch", symbol: "stopwatch.fill")
                    Spacer(minLength: 0); face; Spacer(minLength: 0)
                    controls(32)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                VStack(alignment: .leading, spacing: 7) {
                    if s.laps.isEmpty { Text("Laps appear here.").styled(t, 12, .regular, t.ink2) }
                    ForEach(s.splits.prefix(5), id: \.number) { lap in
                        HStack {
                            Text("Lap \(lap.number)").styled(t, 12, .regular, t.ink2)
                            Spacer()
                            Text(Fmt.duration(lap.time.rounded(.down))).font(t.font(13, .semibold).monospacedDigit())
                        }
                    }
                    Spacer(minLength: 0)
                }
                .frame(width: 124)
            }
        }
    }
}

struct PomodoroView: View {
    @Environment(\.theme) var t
    @Environment(\.fmt) var fmt
    var c: Ctx

    var body: some View {
        let set = c.data.settings
        let s = c.data.pomodoro.resolved(at: c.date, settings: set)
        let color = s.phase == .focus ? t.accent : t.accent2
        let ring = { (w: CGFloat, f: CGFloat) in
            Ring(progress: s.progress(at: c.date, settings: set), width: w, color: color) {
                Remaining(endsAt: s.endsAt, seconds: s.remaining(at: c.date, settings: set), now: c.date, size: f)
            }
        }
        let play = GlyphButton(symbol: s.isRunning ? "pause.fill" : "play.fill", label: s.isRunning ? "Pause" : "Start",
                               intent: PomodoroIntent(.toggle), prominent: true, size: c.size == .small ? 27 : 34)
        if c.size == .small {
            VStack(spacing: 6) {
                HStack {
                    Text(s.phase.title).styled(t, 12, .semibold, color).lineLimit(1)
                    Spacer()
                    dots(s.completed, 6)
                }
                ring(6, 19).frame(maxHeight: .infinity)
                HStack(spacing: 8) {
                    play
                    GlyphButton(symbol: "forward.end.fill", label: "Skip", intent: PomodoroIntent(.skip), size: 27)
                }
            }
        } else {
            HStack(spacing: 20) {
                ring(10, 29).frame(width: 138)
                VStack(alignment: .leading, spacing: 4) {
                    Header(title: "Pomodoro", symbol: "brain.head.profile")
                    Spacer(minLength: 0)
                    Text(s.phase.title).styled(t, 18, .semibold, color).widgetAccentable()
                    HStack(spacing: 7) {
                        dots(s.completed, 7)
                        Text("\(s.completed) today").styled(t, 12, .regular, t.ink2)
                    }
                    Spacer(minLength: 0)
                    HStack(spacing: 8) {
                        play
                        GlyphButton(symbol: "forward.end.fill", label: "Skip", intent: PomodoroIntent(.skip), size: 34)
                        GlyphButton(symbol: "arrow.counterclockwise", label: "Reset", intent: PomodoroIntent(.reset), size: 34)
                    }
                }
                .lineLimit(1)
            }
        }
    }

    /// Progress through the set of four before a long break.
    private func dots(_ completed: Int, _ size: CGFloat) -> some View {
        let filled = completed == 0 ? 0 : (completed - 1) % 4 + 1
        return HStack(spacing: 3.5) {
            ForEach(0..<4, id: \.self) { i in
                RoundedRectangle(cornerRadius: t.corner == 0 ? 0 : size).fill(i < filled ? t.accent.color : t.track).frame(width: size, height: size)
            }
        }
    }
}

struct CountdownView: View {
    @Environment(\.theme) var t
    @Environment(\.fmt) var fmt
    var c: Ctx

    private func unit(_ n: Int) -> String { n < 0 ? (n == -1 ? "day ago" : "days ago") : n == 0 ? "today" : n == 1 ? "day" : "days" }

    var body: some View {
        let all = c.data.countdowns.sortedForDisplay(now: c.date)
        let item = all.first { $0.id.uuidString == c.options.itemID } ?? all.first
        if let item {
            let n = item.daysRemaining(from: c.date)
            switch c.size {
            case .small:
                VStack(alignment: .leading, spacing: 0) {
                    Image(systemName: item.symbol).font(.system(size: 17, weight: .semibold)).foregroundStyle(t.accent.color).widgetAccentable()
                    Spacer(minLength: 0)
                    number(n, 58)
                    Spacer(minLength: 0)
                    Text(item.title).styled(t, 14, .semibold).lineLimit(1)
                    Text(fmt.template("dMMMyyyy", item.target(after: c.date))).styled(t, 11, .regular, t.ink2)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            case .medium:
                HStack(alignment: .center, spacing: 18) {
                    number(n, 88).layoutPriority(1)
                    Spacer(minLength: 0)
                    VStack(alignment: .trailing, spacing: 5) {
                        Image(systemName: item.symbol).font(.system(size: 26, weight: .semibold)).foregroundStyle(t.accent.color).widgetAccentable()
                        Spacer(minLength: 0)
                        Text(item.title).styled(t, 17, .semibold).multilineTextAlignment(.trailing).lineLimit(2)
                        Text(fmt.template("EEEdMMMyyyy", item.target(after: c.date))).styled(t, 11.5, .regular, t.ink2).lineLimit(1).fixedSize()
                    }
                }
                .minimumScaleFactor(0.7)
            default:
                VStack(alignment: .leading, spacing: 0) {
                    Header(title: "Countdowns", symbol: "hourglass")
                    ForEach(all.prefix(5)) { i in
                        Spacer(minLength: 0)
                        HStack(spacing: 12) {
                            Image(systemName: i.symbol).font(.system(size: 15, weight: .semibold)).foregroundStyle(t.accent.color)
                                .frame(width: 34, height: 34).background(t.tile, in: RoundedRectangle(cornerRadius: t.corner))
                            VStack(alignment: .leading, spacing: 1) {
                                Text(i.title).styled(t, 15, .semibold)
                                Text(fmt.template("EEEdMMM", i.target(after: c.date))).styled(t, 11.5, .regular, t.ink2)
                            }
                            Spacer()
                            number(i.daysRemaining(from: c.date), 30)
                        }
                        .lineLimit(1)
                    }
                    Spacer(minLength: 0)
                }
            }
        } else {
            Notice(symbol: "hourglass", title: "No countdowns", message: "Add a date in DeskWidgets.")
        }
    }

    private func number(_ n: Int, _ size: CGFloat) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 5) {
            if n != 0 { Text("\(abs(n))").font(t.number(size)) }
            Text(n == 0 ? "Today" : unit(n)).styled(t, n == 0 ? size * 0.55 : max(12, size * 0.24), .medium, n == 0 ? t.accent : t.ink2)
        }
        .lineLimit(1).minimumScaleFactor(0.5)
    }
}

struct TimeProgressView: View {
    @Environment(\.theme) var t
    @Environment(\.fmt) var fmt
    var c: Ctx

    private func title(_ s: ProgressSpan) -> String {
        switch s {
        case .day: fmt.weekday(c.date)
        case .week: "Week \(Calendar.current.component(.weekOfYear, from: c.date))"
        case .month: fmt.month(c.date)
        case .year: fmt.year(c.date)
        }
    }

    var body: some View {
        let cal = Calendar.current
        switch c.size {
        case .small:
            let f = c.options.span.fraction(at: c.date)
            Ring(progress: f, width: 9) {
                VStack(spacing: 0) {
                    HStack(alignment: .firstTextBaseline, spacing: 1) {
                        Text("\(Int(f * 100))").font(t.number(32))
                        Text("%").styled(t, 14, .medium, t.ink2)
                    }
                    Text(title(c.options.span)).styled(t, 12, .medium, t.ink2)
                }
                .lineLimit(1).minimumScaleFactor(0.6)
            }
        case .medium:
            VStack(spacing: 11) {
                ForEach([ProgressSpan.day, .week, .month, .year], id: \.self) { s in
                    let f = s.fraction(at: c.date)
                    HStack(spacing: 12) {
                        Text(title(s)).styled(t, 12.5, .semibold).frame(width: 82, alignment: .leading)
                        Bar(progress: f, height: 9, color: s == .day ? t.accent2 : t.accent)
                        Text("\(Int(f * 100))%").font(t.font(12.5, .medium).monospacedDigit()).foregroundStyle(t.ink2.color).frame(width: 38, alignment: .trailing)
                    }
                    .lineLimit(1).minimumScaleFactor(0.7)
                }
            }
            .frame(maxHeight: .infinity)
        default:
            let total = cal.range(of: .day, in: .year, for: c.date)!.count
            let today = cal.ordinality(of: .day, in: .year, for: c.date)!
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .firstTextBaseline) {
                    Text(fmt.year(c.date)).font(t.number(30))
                    Spacer()
                    Text("\(total - today) days left").styled(t, 13, .medium, t.ink2)
                }
                .lineLimit(1)
                Canvas { ctx, size in
                    let cols = 20, rows = (total + cols - 1) / cols
                    let step = min(size.width / CGFloat(cols), size.height / CGFloat(rows)), d = step * 0.62
                    let x0 = (size.width - step * CGFloat(cols) + step - d) / 2
                    for i in 0..<total {
                        let r = CGRect(x: x0 + CGFloat(i % cols) * step, y: CGFloat(i / cols) * step, width: d, height: d)
                        let path = t.corner == 0 ? Path(r) : Path(ellipseIn: r)
                        let color = i + 1 == today ? t.accent.color : t.ink.color.opacity(i + 1 < today ? 0.85 : 0.17)
                        ctx.fill(i + 1 == today ? (t.corner == 0 ? Path(r.insetBy(dx: -2, dy: -2)) : Path(ellipseIn: r.insetBy(dx: -2, dy: -2))) : path, with: .color(color))
                    }
                }
                .accessibilityLabel("Day \(today) of \(total)")
            }
        }
    }
}
