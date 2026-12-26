import XCTest

final class LogicTests: XCTestCase {
    private var cal: Calendar = { var c = Calendar(identifier: .gregorian); c.timeZone = TimeZone(identifier: "Europe/Vienna")!; c.firstWeekday = 2; return c }()
    private func date(_ y: Int, _ m: Int, _ d: Int, _ h: Int = 0, _ min: Int = 0) -> Date {
        cal.date(from: DateComponents(year: y, month: m, day: d, hour: h, minute: min))!
    }
    private func utc(_ s: String) -> Date { ISO8601DateFormatter().date(from: s)! }

    // MARK: Timers

    func testTimerLifecycle() {
        let t0 = date(2026, 1, 1)
        var t = TimerState(duration: 600)
        XCTAssertEqual(t.phase(at: t0), .idle)
        t.toggle(at: t0)
        XCTAssertEqual(t.phase(at: t0), .running)
        XCTAssertEqual(t.progress(at: t0.addingTimeInterval(150)), 0.25, accuracy: 0.001)
        t.toggle(at: t0.addingTimeInterval(200))
        XCTAssertEqual(t.phase(at: t0.addingTimeInterval(9999)), .paused)
        XCTAssertEqual(t.remaining(at: t0.addingTimeInterval(9999)), 400)
        t.toggle(at: t0.addingTimeInterval(1000))
        XCTAssertEqual(t.phase(at: t0.addingTimeInterval(1400)), .finished)
        t.toggle(at: t0.addingTimeInterval(1500))
        XCTAssertEqual(t.phase(at: t0.addingTimeInterval(1500)), .idle)
        XCTAssertEqual(t.duration, 600)
    }

    func testTimerPresetOnlyAppliesWhenIdleAndChanged() {
        let t0 = date(2026, 1, 1)
        var t = TimerState().applying(preset: 20)
        XCTAssertEqual(t.duration, 1200)
        t.adjust(minutes: 5, at: t0)
        XCTAssertEqual(t.applying(preset: 20).duration, 1500, "the user's adjustment survives")
        XCTAssertEqual(t.applying(preset: 5).duration, 300)
        t.toggle(at: t0)
        XCTAssertEqual(t.applying(preset: 5).duration, 1500, "never changes a running timer")
        t = TimerState(duration: 60); t.adjust(minutes: -5, at: t0)
        XCTAssertEqual(t.duration, 60)
    }

    func testStopwatchLaps() {
        let t0 = date(2026, 1, 1)
        var s = StopwatchState()
        s.toggle(at: t0)
        s.lapOrReset(at: t0.addingTimeInterval(10))
        s.lapOrReset(at: t0.addingTimeInterval(25))
        s.toggle(at: t0.addingTimeInterval(30))
        s.toggle(at: t0.addingTimeInterval(100))
        XCTAssertEqual(s.elapsed(at: t0.addingTimeInterval(105)), 35)
        XCTAssertEqual(s.splits.map(\.time), [15, 10])
        s.toggle(at: t0.addingTimeInterval(105)); s.lapOrReset(at: t0)
        XCTAssertEqual(s, StopwatchState())
    }

    func testPomodoroCreditsFinishedSessions() {
        let set = AppSettings()
        var now = date(2026, 1, 1, 9), p = PomodoroState()
        for n in 1...4 {
            p.toggle(at: now, settings: set)
            now += 25 * 60 + 5
            p = p.resolved(at: now, settings: set, calendar: cal)
            XCTAssertEqual(p.completed, n)
            XCTAssertEqual(p.phase, n == 4 ? .longBreak : .shortBreak)
            XCTAssertFalse(p.isRunning, "the next phase waits for the user")
            p.skip(at: now, settings: set)
        }
        p.skip(at: now, settings: set)
        XCTAssertEqual(p.completed, 4, "skipping does not count")
        XCTAssertEqual(p.resolved(at: now + 86400, settings: set, calendar: cal).completed, 0)
    }

    // MARK: Days

    func testHabitStreak() {
        var h = Habit(name: "x"); let now = date(2026, 3, 30, 12) // the day after a DST change
        for d in 1...3 { h.toggle(on: cal.date(byAdding: .day, value: -d, to: now)!, calendar: cal) }
        XCTAssertEqual(h.streak(asOf: now, calendar: cal), 3, "today still open")
        h.toggle(on: now, calendar: cal)
        XCTAssertEqual(h.streak(asOf: now, calendar: cal), 4)
        h.toggle(on: date(2026, 3, 29, 1), calendar: cal)
        XCTAssertEqual(h.streak(asOf: now, calendar: cal), 1)
    }

    func testCountdown() {
        let now = date(2026, 12, 26, 15)
        XCTAssertEqual(CountdownItem(title: "", date: date(2026, 12, 27)).daysRemaining(from: now, calendar: cal), 1)
        XCTAssertEqual(CountdownItem(title: "", date: date(2026, 12, 20)).daysRemaining(from: now, calendar: cal), -6)
        XCTAssertEqual(CountdownItem(title: "", date: date(1990, 12, 26, 9), yearly: true).daysRemaining(from: now, calendar: cal), 0)
        XCTAssertEqual(CountdownItem(title: "", date: date(1990, 12, 25), yearly: true).daysRemaining(from: now, calendar: cal), 364)
        XCTAssertEqual(CountdownItem(title: "", date: date(2024, 2, 29), yearly: true).target(after: now, calendar: cal), date(2027, 3, 1))
        let list = [CountdownItem(title: "past", date: date(2026, 12, 25)), CountdownItem(title: "far", date: date(2027, 5, 1)), CountdownItem(title: "near", date: date(2027, 1, 1))]
        XCTAssertEqual(list.sortedForDisplay(now: now, calendar: cal).map(\.title), ["near", "far", "past"])
    }

    func testWaterResetsAtMidnight() {
        var w = WaterLog(); let d = Date()
        w.add(1, on: d); w.add(1, on: d); w.add(-5, on: d)
        XCTAssertEqual(w.count(on: d), 0)
        w.add(3, on: d)
        XCTAssertEqual(w.count(on: d.addingTimeInterval(86400)), 0)
    }

    func testMonthGrid() {
        let g = MonthGrid(containing: date(2026, 2, 10), calendar: cal) // Feb 2026 starts on Sunday
        XCTAssertEqual(g.weeks.count, 5)
        XCTAssertEqual(cal.component(.day, from: g.days[0]), 26)
        XCTAssertEqual(g.days.filter(g.inMonth).count, 28)
        var us = cal; us.firstWeekday = 1
        XCTAssertEqual(MonthGrid(containing: date(2026, 2, 10), calendar: us).weeks.count, 4)
    }

    func testProgress() {
        XCTAssertEqual(ProgressSpan.day.fraction(at: date(2026, 6, 1, 12), calendar: cal), 0.5, accuracy: 0.001)
        XCTAssertEqual(ProgressSpan.year.fraction(at: date(2026, 1, 1), calendar: cal), 0)
    }

    func testWorldClockOffsets() {
        let d = utc("2026-12-26T12:00:00Z"), home = TimeZone(identifier: "Europe/Vienna")!
        XCTAssertEqual(WorldClockView.offset(TimeZone(identifier: "Asia/Kolkata")!, at: d, home: home), "+4:30h")
        XCTAssertEqual(WorldClockView.offset(TimeZone(identifier: "America/New_York")!, at: d, home: home), "−6h")
        XCTAssertEqual(WorldClockView.offset(home, at: d, home: home), "Same time")
    }

    func testWordClock() {
        XCTAssertTrue(WordClock.grid.allSatisfy { $0.count == 11 })
        XCTAssertEqual(WordClock.phrase(hour: 0, minute: 0), "IT IS TWELVE OCLOCK")
        XCTAssertEqual(WordClock.phrase(hour: 9, minute: 17), "IT IS A QUARTER PAST NINE")
        XCTAssertEqual(WordClock.phrase(hour: 10, minute: 33), "IT IS HALF PAST TEN")
        XCTAssertEqual(WordClock.phrase(hour: 23, minute: 36), "IT IS TWENTY FIVE TO TWELVE")
        XCTAssertEqual(WordClock.phrase(hour: 12, minute: 59), "IT IS FIVE TO ONE")
        let names = ["TWELVE", "ONE", "TWO", "THREE", "FOUR", "FIVE", "SIX", "SEVEN", "EIGHT", "NINE", "TEN", "ELEVEN"]
        for h in 0..<24 { XCTAssertEqual(WordClock.phrase(hour: h, minute: 2), "IT IS \(names[h % 12]) OCLOCK") }
    }

    // MARK: Sky

    /// Against Open-Meteo's published times for the same places.
    func testSunAgainstReference() {
        guard case .normal(let rise, _) = Sun.day(Date(timeIntervalSince1970: 1_798_280_000), latitude: 44.7966, longitude: 20.5043, zone: TimeZone(identifier: "Europe/Belgrade")!) else { return XCTFail() }
        XCTAssertEqual(rise.timeIntervalSince1970, 1_798_265_663, accuracy: 120)
        // Greenwich, 21 June 2024: 04:43 and 21:21 BST.
        guard case .normal(let r, let s) = Sun.day(utc("2024-06-21T12:00:00Z"), latitude: 51.48, longitude: 0, zone: TimeZone(identifier: "Europe/London")!) else { return XCTFail() }
        XCTAssertEqual(r.timeIntervalSince(utc("2024-06-21T03:43:00Z")), 0, accuracy: 120)
        XCTAssertEqual(s.timeIntervalSince(utc("2024-06-21T20:21:00Z")), 0, accuracy: 120)
    }

    func testSunFarFromGreenwichStaysOnLocalDay() {
        for (id, lat, lon) in [("Pacific/Auckland", -36.85, 174.76), ("America/Los_Angeles", 34.05, -118.24), ("Pacific/Kiritimati", 1.87, -157.4)] {
            var c = Calendar(identifier: .gregorian); c.timeZone = TimeZone(identifier: id)!
            let noon = c.date(from: DateComponents(year: 2026, month: 12, day: 26, hour: 12))!
            guard case .normal(let r, let s) = Sun.day(noon, latitude: lat, longitude: lon, zone: c.timeZone) else { return XCTFail() }
            XCTAssertTrue(c.isDate(r, inSameDayAs: noon), id); XCTAssertTrue(c.isDate(s, inSameDayAs: noon), id)
            XCTAssertLessThan(r, s)
        }
    }

    func testPolarDays() {
        let oslo = TimeZone(identifier: "Europe/Oslo")!
        XCTAssertEqual(Sun.day(utc("2026-06-21T12:00:00Z"), latitude: 69.65, longitude: 18.96, zone: oslo), .alwaysUp)
        XCTAssertEqual(Sun.day(utc("2026-12-21T12:00:00Z"), latitude: 69.65, longitude: 18.96, zone: oslo), .alwaysDown)
    }

    func testMoonAgainstPublishedPhases() {
        // Total solar eclipse, 8 April 2024: new moon 18:21 UTC. Full moon 25 January 2024 17:54 UTC.
        XCTAssertEqual(Moon.next(0, after: utc("2024-04-01T00:00:00Z")).timeIntervalSince(utc("2024-04-08T18:21:00Z")), 0, accuracy: 3600)
        XCTAssertEqual(Moon.next(180, after: utc("2024-01-15T00:00:00Z")).timeIntervalSince(utc("2024-01-25T17:54:00Z")), 0, accuracy: 3600)
        XCTAssertGreaterThan(Moon.illumination(utc("2024-01-25T17:54:00Z")), 0.99)
        XCTAssertEqual(Moon.name(utc("2024-04-15T19:13:00Z")), "First quarter")
    }

    // MARK: Network cache

    private func tempStore() -> Store { Store(directory: FileManager.default.temporaryDirectory.appending(path: "dw-\(UUID())")) }

    func testCacheFallsBackToOldDataThenFails() async {
        struct V: Codable, Equatable { var n: Int }
        let store = tempStore(), url = URL(string: "https://example.invalid")!, t0 = date(2026, 1, 1)
        let good = RemoteCache(store: store) { _ in Data(#"{"n":1}"#.utf8) }
        let bad = RemoteCache(store: store) { _ in throw URLError(.notConnectedToInternet) }
        if case .failed(let why) = await bad.get(url, key: "k", ttl: 60, maxAge: 1000, now: t0) as Feed<V> { XCTAssertEqual(why, "You're offline") } else { XCTFail() }
        guard case .ready(let v, nil) = await good.get(url, key: "k", ttl: 60, maxAge: 1000, now: t0) as Feed<V> else { return XCTFail() }
        XCTAssertEqual(v.n, 1)
        guard case .ready(_, nil) = await bad.get(url, key: "k", ttl: 60, maxAge: 1000, now: t0 + 30) as Feed<V> else { return XCTFail("fresh cache needs no network") }
        guard case .ready(_, let old?) = await bad.get(url, key: "k", ttl: 60, maxAge: 1000, now: t0 + 500) as Feed<V> else { return XCTFail("must be marked stale") }
        XCTAssertEqual(old, t0)
        guard case .failed = await bad.get(url, key: "k", ttl: 60, maxAge: 1000, now: t0 + 2000) as Feed<V> else { return XCTFail("too old to show") }
    }

    func testCurrentWeatherBecomesForecastWhenOld() {
        let now = Date(), w = SampleData.make(now: now).weather.value!
        XCTAssertFalse(w.now(at: now).isForecast)
        XCTAssertTrue(w.now(at: now + 3 * 3600).isForecast)
        XCTAssertLessThanOrEqual(w.upcomingHours(from: now, count: 1)[0].date, now)
    }

    func testStoreUpdatesFromManyWritersAreNotLost() {
        let s = tempStore()
        DispatchQueue.concurrentPerform(iterations: 100) { i in s.update(.counters) { $0.append(Counter(name: "\(i)")) } }
        XCTAssertEqual(s.load(.counters).count, 100)
    }

    /// What the buttons in the widgets do. In tests the shared store is a temporary folder.
    func testWidgetButtons() async throws {
        let s = Store.shared
        XCTAssertNil(AppGroup.folder, "tests must never touch real data")
        let todo = TodoItem(title: "a"), habit = Habit(name: "b"), counter = Counter(name: "c", value: 4, step: 3)
        s.save(.todos, [todo]); s.save(.habits, [habit]); s.save(.counters, [counter]); s.save(.water, WaterLog()); s.save(.stopwatch, StopwatchState())
        _ = try await ToggleTodoIntent(todo.id).perform()
        XCTAssertTrue(s.load(.todos)[0].done); XCTAssertNotNil(s.load(.todos)[0].completedAt)
        _ = try await ToggleTodoIntent(todo.id).perform()
        XCTAssertFalse(s.load(.todos)[0].done)
        _ = try await ToggleHabitIntent(habit.id).perform()
        XCTAssertTrue(s.load(.habits)[0].isDone(on: Date()))
        _ = try await CounterIntent(counter.id, -1).perform()
        XCTAssertEqual(s.load(.counters)[0].value, 1)
        _ = try await WaterIntent(1).perform()
        XCTAssertEqual(s.load(.water).count(on: Date()), 1)
        _ = try await StopwatchIntent(toggle: true).perform()
        XCTAssertTrue(s.load(.stopwatch).isRunning)
        _ = try await ToggleTodoIntent(UUID()).perform() // deleted meanwhile: no effect
        XCTAssertEqual(s.load(.todos).count, 1)
    }

    // MARK: Timelines

    func testTimelinesAreOrderedAndSparse() {
        let now = Date(), d = SampleData.make(now: now)
        for kind in WidgetKind.allCases {
            let p = TimelinePlanner.plan(kind, d, now: now)
            XCTAssertEqual(p.dates.first, now, kind.rawValue)
            XCTAssertEqual(p.dates, p.dates.sorted(), kind.rawValue)
            XCTAssertLessThanOrEqual(p.dates.count, 160, kind.rawValue)
            XCTAssertGreaterThanOrEqual(p.reload.timeIntervalSince(now), 60, kind.rawValue)
        }
    }

    func testRunningTimerTimelineEndsExactly() {
        let now = Date(); var d = WidgetData()
        d.timer = TimerState(duration: 1500); d.timer.toggle(at: now)
        let p = TimelinePlanner.plan(.timer, d, now: now)
        XCTAssertEqual(p.dates.last, d.timer.endsAt)
        XCTAssertGreaterThan(p.dates.count, 50)
    }

    // MARK: Catalog and themes

    func testCatalog() {
        XCTAssertEqual(Set(WidgetKind.allCases.map(\.kindID)).count, WidgetKind.allCases.count)
        XCTAssertTrue(WidgetKind.allCases.allSatisfy { !$0.sizes.isEmpty })
    }

    /// Text at least 4.5:1, accents (used large or bold) at least 3:1, on both ends of the background.
    func testThemeContrast() {
        for id in ThemeID.allCases { for dark in [true, false] {
            let t = Theme.make(id, dark: dark, custom: CustomTheme())
            for bg in t.background {
                XCTAssertGreaterThanOrEqual(t.ink.contrast(on: bg), 7, "\(id) ink")
                XCTAssertGreaterThanOrEqual(t.ink2.contrast(on: bg), 4.5, "\(id) ink2")
                for c in [t.accent, t.accent2, t.good, t.warn, t.bad] { XCTAssertGreaterThanOrEqual(c.contrast(on: bg), 3, "\(id) accent") }
            }
        } }
    }
}
