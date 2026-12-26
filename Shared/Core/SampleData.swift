import Foundation

/// Invented content for previews only. Every view drawn from it shows a "Sample" tag.
enum SampleData {
    static func make(now: Date = Date(), settings: AppSettings = AppSettings()) -> WidgetData {
        let cal = Calendar.current
        var d = WidgetData()
        d.settings = settings
        d.isSample = true
        d.loadedAt = now
        d.place = Place(name: "Lisbon", region: "Portugal", latitude: 38.72, longitude: -9.14, timeZone: "Europe/Lisbon")
        d.weather = .ready(weather(now), asOf: nil)
        d.air = .ready(AirReport(current: .init(time: now.timeIntervalSince1970, european_aqi: 28, us_aqi: 42, pm2_5: 8.1, pm10: 14.6, ozone: 61, nitrogen_dioxide: 12)), asOf: nil)
        let today = cal.startOfDay(for: now)
        func at(_ day: Int, _ h: Double) -> Date { cal.date(byAdding: .day, value: day, to: today)!.addingTimeInterval(h * 3600) }
        let next = (now.timeIntervalSince1970 / 1800).rounded(.up) * 1800
        let soon = Date(timeIntervalSince1970: next)
        d.events = .ready([
            EventItem(id: "1", title: "Design review", start: soon, end: soon.addingTimeInterval(2700), allDay: false, location: "Studio B", color: 0x3B82F6, calendar: "Work"),
            EventItem(id: "2", title: "Lunch with Ana", start: soon.addingTimeInterval(7200), end: soon.addingTimeInterval(10800), allDay: false, location: "Rua Augusta 12", color: 0xF59E0B, calendar: "Home"),
            EventItem(id: "3", title: "Ship build 42", start: at(1, 10), end: at(1, 11), allDay: false, location: nil, color: 0x3B82F6, calendar: "Work"),
            EventItem(id: "4", title: "Mum's birthday", start: at(2, 0), end: at(3, 0), allDay: true, location: nil, color: 0xEC4899, calendar: "Family"),
            EventItem(id: "5", title: "Climbing", start: at(3, 18), end: at(3, 20), allDay: false, location: "Vertigo", color: 0x10B981, calendar: "Home"),
            EventItem(id: "6", title: "Dentist", start: at(4, 9), end: at(4, 9.5), allDay: false, location: nil, color: 0xF59E0B, calendar: "Home"),
        ], asOf: nil)
        d.reminders = .ready([
            ReminderItem(id: "1", title: "Send invoice", due: at(0, 17), hasTime: true, priority: 1, list: "Work", color: 0xEF4444),
            ReminderItem(id: "2", title: "Water the ferns", due: at(1, 0), hasTime: false, priority: 0, list: "Home", color: 0x10B981),
            ReminderItem(id: "3", title: "Book train tickets", due: at(2, 9), hasTime: true, priority: 0, list: "Travel", color: 0x3B82F6),
            ReminderItem(id: "4", title: "Return library books", due: nil, hasTime: false, priority: 0, list: "Home", color: 0x10B981),
            ReminderItem(id: "5", title: "Renew passport", due: nil, hasTime: false, priority: 0, list: "Travel", color: 0x3B82F6),
        ], asOf: nil)
        var rates: [String: [String: Double]] = [:]
        for i in 0..<22 {
            let t = Double(i)
            rates[DayKey.make(now.addingTimeInterval((t - 22) * 86400))] = [
                "USD": 1.07 + 0.012 * sin(t / 4) + t * 0.0006, "GBP": 0.838 - 0.004 * cos(t / 3),
                "CHF": 0.941 + 0.005 * sin(t / 5 + 1), "JPY": 163.2 - t * 0.12 + sin(t),
            ]
        }
        d.rates = .ready(RatesReport(base: "EUR", rates: rates), asOf: nil)
        d.battery = BatteryInfo(percent: 76, charging: false, pluggedIn: false, minutesLeft: 344)
        d.storage = StorageInfo(name: "Macintosh HD", total: 494_384_795_648, available: 187_300_000_000)
        d.system = SystemSnapshot(cpu: 0.23, memoryUsed: 11_300_000_000, memoryTotal: 17_179_869_184, bootTime: now.addingTimeInterval(-277_000),
                                  thermal: 0, cores: 10, chip: "Apple M4", model: "Mac16,12", osVersion: "26.0.0", lowPower: false)
        d.todos = [
            TodoItem(title: "Finish the pitch deck", important: true), TodoItem(title: "Call the landlord"),
            TodoItem(title: "Pick up film from the lab"), TodoItem(title: "Order coffee beans", done: true, completedAt: now),
            TodoItem(title: "Plan Saturday hike"), TodoItem(title: "Back up the laptop"),
        ]
        func habit(_ n: String, _ s: String, _ pattern: [Bool]) -> Habit {
            var h = Habit(name: n, symbol: s)
            for i in 0..<35 where pattern[i % pattern.count] { h.days.insert(DayKey.make(cal.date(byAdding: .day, value: -i, to: now)!)) }
            return h
        }
        d.habits = [
            habit("Read", "book.fill", [true, true, true, true, true, true, false]),
            habit("Run", "figure.run", [false, true, false, true, true]),
            habit("Stretch", "figure.flexibility", [true, true, false, true]),
            habit("No sugar", "leaf.fill", [false, true, true, true, false]),
        ]
        d.notes = [Note(title: "Studio", body: "Paint: warm white, matte.\nShelf brackets, 24 cm.\nAsk Rui about the lamp.\nMeasure the window before Friday.")]
        d.countdowns = [
            CountdownItem(title: "Lisbon to Porto", date: at(12, 9), symbol: "tram.fill"),
            CountdownItem(title: "Ski trip", date: at(48, 9), symbol: "snowflake"),
            CountdownItem(title: "Marathon", date: at(103, 9), symbol: "figure.run"),
            CountdownItem(title: "Ten years", date: at(210, 9), symbol: "heart.fill"),
        ]
        d.counters = [Counter(name: "Books this year", value: 17)]
        d.water = WaterLog(day: DayKey.make(now), glasses: 5)
        d.timer = TimerState(duration: 900, pausedRemaining: 552)
        d.stopwatch = StopwatchState(startedAt: nil, accumulated: 254, laps: [61, 124, 189])
        d.pomodoro = PomodoroState(phase: .focus, pausedRemaining: 1044, completed: 2, day: DayKey.make(now))
        d.decision = Decision(dice: 5, coinHeads: true)
        return d
    }

    private static func weather(_ now: Date) -> WeatherReport {
        let hour0 = (now.timeIntervalSince1970 / 3600).rounded(.down) * 3600 - 3600
        let codes = [1, 2, 2, 3, 61, 80, 3, 2, 1, 0, 0, 0]
        let h = 0..<60
        var lisbon = Calendar(identifier: .gregorian)
        lisbon.timeZone = TimeZone(identifier: "Europe/Lisbon")!
        let day0 = lisbon.startOfDay(for: now).timeIntervalSince1970
        let hourOfDay = { (i: Int) in Calendar.current.component(.hour, from: Date(timeIntervalSince1970: hour0 + Double(i) * 3600)) }
        return WeatherReport(
            current: .init(time: now.timeIntervalSince1970, temperature_2m: 18.4, relative_humidity_2m: 64, apparent_temperature: 17.6, is_day: 1,
                           precipitation: 0, weather_code: 2, pressure_msl: 1016, wind_speed_10m: 14.2, wind_direction_10m: 305, wind_gusts_10m: 27),
            hourly: .init(time: h.map { hour0 + Double($0) * 3600 },
                          temperature_2m: h.map { 16.5 + 4.2 * sin((Double(hourOfDay($0)) - 9) / 24 * 2 * .pi) },
                          weather_code: h.map { codes[$0 % 12] }, precipitation_probability: h.map { [0, 5, 10, 25, 70, 55, 20, 5, 0, 0, 0, 0][$0 % 12] },
                          is_day: h.map { (7...19).contains(hourOfDay($0)) ? 1 : 0 }, uv_index: h.map { max(0, 6 * sin((Double(hourOfDay($0)) - 7) / 12 * .pi)) }),
            daily: .init(time: (0..<10).map { day0 + Double($0) * 86400 }, weather_code: [2, 61, 3, 0, 1, 80, 2, 0, 0, 3],
                         temperature_2m_max: [20.7, 17.2, 18.9, 22.4, 24.1, 21, 19.5, 23, 24.8, 22],
                         temperature_2m_min: [12.6, 11.9, 10.4, 11.8, 13.9, 14.2, 12, 11.7, 13.3, 14],
                         sunrise: Array(repeating: nil, count: 10), sunset: Array(repeating: nil, count: 10),
                         uv_index_max: Array(repeating: 6, count: 10), precipitation_probability_max: [10, 80, 30, 0, 5, 65, 15, 0, 0, 20]),
            timezone: "Europe/Lisbon")
    }

    /// For the system's widget gallery: keep whatever is real, fill the rest with samples.
    static func gallery(_ kind: WidgetKind, real d: WidgetData, now: Date = Date()) -> WidgetData {
        let usable: Bool = switch kind {
        case .weather, .hourly, .daily, .conditions, .wind: d.weather.value != nil
        case .air: d.air.value != nil
        case .month, .week, .agenda: d.events.value?.isEmpty == false
        case .reminders: d.reminders.value?.isEmpty == false
        case .dashboard: d.weather.value != nil && d.events.value != nil
        case .rates: d.rates.value != nil
        case .todo: !d.todos.isEmpty
        case .habits: !d.habits.isEmpty
        case .notes: !d.notes.isEmpty
        case .countdown: !d.countdowns.isEmpty
        case .counter: !d.counters.isEmpty
        case .sun: d.place != nil
        case .battery: d.battery != nil
        default: true
        }
        return usable ? d : make(now: now, settings: d.settings)
    }
}
