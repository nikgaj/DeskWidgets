import Foundation

/// Everything a widget view may need. Only the parts its kind uses are filled.
struct WidgetData {
    var settings = AppSettings()
    var place: Place?
    var weather: Feed<WeatherReport> = .needsSetup
    var air: Feed<AirReport> = .needsSetup
    var events: Feed<[EventItem]> = .notDetermined
    var reminders: Feed<[ReminderItem]> = .notDetermined
    var rates: Feed<RatesReport> = .needsSetup
    var ratesBase = "EUR"
    var battery: BatteryInfo?
    var storage: StorageInfo?
    var system: SystemSnapshot?
    var todos: [TodoItem] = []
    var habits: [Habit] = []
    var notes: [Note] = []
    var countdowns: [CountdownItem] = []
    var counters: [Counter] = []
    var photos: [PhotoItem] = []
    var launcher: [LauncherApp] = []
    var water = WaterLog()
    var timer = TimerState()
    var stopwatch = StopwatchState()
    var pomodoro = PomodoroState()
    var decision = Decision()
    var blocked = false      // the shared folder can't be read
    var isSample = false
    var loadedAt = Date()
}

enum DataLoader {
    static func load(_ kind: WidgetKind, _ options: WidgetOptions, store: Store = .shared,
                     now: Date = Date(), cacheOnly: Bool = false) async -> WidgetData {
        var d = WidgetData()
        d.loadedAt = now
        d.blocked = store.directory == Store.shared.directory && !Store.isShared
        d.settings = store.load(.settings)
        d.place = options.place ?? d.settings.place
        let cache = RemoteCache(store: store)

        switch kind {
        case .weather, .hourly, .daily, .conditions, .wind:
            if let p = d.place { d.weather = await OpenMeteo.weather(p, cache: cache, cacheOnly: cacheOnly) }
        case .air:
            if let p = d.place { d.air = await OpenMeteo.air(p, cache: cache, cacheOnly: cacheOnly) }
        case .month, .week, .agenda:
            d.events = EventAccess.events(from: weekStart(now), days: 21, store: store)
        case .reminders:
            d.reminders = await EventAccess.reminders(store: store)
        case .dashboard:
            if let p = d.place { d.weather = await OpenMeteo.weather(p, cache: cache, cacheOnly: cacheOnly) }
            d.events = EventAccess.events(from: weekStart(now), days: 21, store: store)
            d.todos = store.load(.todos)
            d.battery = BatteryInfo.read()
        case .rates:
            d.ratesBase = options.base ?? d.settings.currencyBase
            d.rates = await RatesReport.load(base: d.ratesBase, targets: d.settings.currencies, cache: cache, cacheOnly: cacheOnly, now: now)
        case .battery: d.battery = BatteryInfo.read()
        case .storage: d.storage = StorageInfo.read()
        case .system, .mac:
            d.system = await SystemSnapshot.read(sample: kind == .mac ? .zero : .milliseconds(700))
        case .todo: d.todos = store.load(.todos)
        case .habits: d.habits = store.load(.habits)
        case .notes: d.notes = store.load(.notes)
        case .countdown: d.countdowns = store.load(.countdowns)
        case .counter: d.counters = store.load(.counters)
        case .photo: d.photos = store.load(.photos)
        case .launcher: d.launcher = store.load(.launcher)
        case .water: d.water = store.load(.water)
        case .timer: d.timer = timer(options, store: store)
        case .stopwatch: d.stopwatch = store.load(.stopwatch)
        case .pomodoro: d.pomodoro = store.load(.pomodoro)
        case .chance: d.decision = store.load(.decision)
        case .digitalClock, .analogClock, .worldClock, .wordClock, .date, .sun, .moon, .progress, .quote, .word: break
        }
        return d
    }

    static func timer(_ o: WidgetOptions, store: Store) -> TimerState {
        (store.load(.timers)[o.slot] ?? TimerState()).applying(preset: o.minutes)
    }

    static func weekStart(_ now: Date, calendar: Calendar = .current) -> Date {
        calendar.dateInterval(of: .weekOfYear, for: now)?.start ?? now
    }
}

/// When each widget should redraw and when it should ask for new data.
/// Redraws planned ahead are free; asking for new data spends the daily budget
/// WidgetKit grants (roughly 40–70 reloads), so it is kept sparse.
enum TimelinePlanner {
    struct Plan: Equatable { var dates: [Date]; var reload: Date }

    static func plan(_ kind: WidgetKind, _ d: WidgetData, now: Date, calendar: Calendar = .current) -> Plan {
        let midnight = calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: now))!
        func every(_ step: TimeInterval, for length: TimeInterval) -> [Date] {
            let first = (now.timeIntervalSince1970 / step).rounded(.down) * step + step
            return [now] + stride(from: first, to: now.timeIntervalSince1970 + length, by: step).map(Date.init(timeIntervalSince1970:))
        }
        func reload(after s: TimeInterval) -> Date { now.addingTimeInterval(s) }

        switch kind {
        case .digitalClock, .analogClock, .worldClock:
            return Plan(dates: every(60, for: 2 * 3600), reload: reload(after: 2 * 3600))
        case .wordClock:
            return Plan(dates: every(300, for: 12 * 3600), reload: reload(after: 12 * 3600))
        case .dashboard:
            return Plan(dates: every(60, for: 3600), reload: reload(after: feedWait(d.weather, 3600)))
        case .date, .quote, .word:
            return Plan(dates: [now, midnight], reload: midnight.addingTimeInterval(3600))
        case .photo, .countdown, .todo, .habits, .notes, .water, .counter, .launcher, .chance:
            return Plan(dates: [now, midnight], reload: midnight.addingTimeInterval(60))
        case .month, .week, .agenda, .reminders:
            let edges = (d.events.value ?? []).flatMap { [$0.start, $0.end] }
                + (d.reminders.value ?? []).compactMap(\.due)
            let soon = Set(edges.filter { $0 > now && $0 < midnight }).sorted().prefix(30)
            return Plan(dates: [now] + soon + [midnight], reload: min(reload(after: 3600), midnight.addingTimeInterval(60)))
        case .weather, .hourly, .daily, .conditions, .wind:
            return Plan(dates: every(3600, for: 6 * 3600), reload: reload(after: feedWait(d.weather, 30 * 60)))
        case .air:
            return Plan(dates: [now], reload: reload(after: feedWait(d.air, 3600)))
        case .rates:
            return Plan(dates: [now], reload: reload(after: feedWait(d.rates, 6 * 3600)))
        case .sun:
            return Plan(dates: every(600, for: 12 * 3600), reload: reload(after: 12 * 3600))
        case .moon, .progress:
            return Plan(dates: every(1800, for: 24 * 3600), reload: reload(after: 24 * 3600))
        case .timer:
            guard let end = d.timer.endsAt, end > now else { return Plan(dates: [now], reload: midnight) }
            return Plan(dates: ring(from: now, to: end, total: d.timer.duration), reload: end.addingTimeInterval(3600))
        case .pomodoro:
            guard let end = d.pomodoro.endsAt, end > now else { return Plan(dates: [now, midnight], reload: midnight) }
            return Plan(dates: ring(from: now, to: end, total: PomodoroState.length(d.pomodoro.phase, d.settings)),
                        reload: end.addingTimeInterval(3600))
        case .stopwatch:
            return Plan(dates: [now], reload: reload(after: 12 * 3600))
        case .battery, .system:
            return Plan(dates: [now], reload: reload(after: 15 * 60))
        case .storage, .mac:
            return Plan(dates: every(3600, for: 6 * 3600), reload: reload(after: 6 * 3600))
        }
    }

    /// Retry sooner after a failure, but not so often that it burns the budget.
    private static func feedWait<T>(_ f: Feed<T>, _ normal: TimeInterval) -> TimeInterval {
        switch f {
        case .failed: min(normal, 15 * 60)
        case .ready(_, let old?) where old < Date(): min(normal, 20 * 60)
        default: normal
        }
    }

    /// Steps for a progress ring: about 1.5% each, plus the exact end.
    private static func ring(from now: Date, to end: Date, total: TimeInterval) -> [Date] {
        let step = max(5, total / 64)
        return [now] + stride(from: now.timeIntervalSince1970 + step, to: end.timeIntervalSince1970 - 1, by: step)
            .map(Date.init(timeIntervalSince1970:)) + [end]
    }
}
