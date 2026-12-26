import Foundation

// MARK: Settings

struct Place: Codable, Hashable, Identifiable {
    var name: String
    var region: String
    var latitude: Double
    var longitude: Double
    var timeZone: String

    var id: String { String(format: "%.3f,%.3f|%@", latitude, longitude, name) }
    var zone: TimeZone { TimeZone(identifier: timeZone) ?? .current }
}

struct WorldCity: Codable, Hashable, Identifiable {
    var name: String
    var timeZone: String
    var id: String { name + "|" + timeZone }
    var zone: TimeZone { TimeZone(identifier: timeZone) ?? .current }
}

enum HourStyle: String, Codable, CaseIterable { case system, twelve, twentyFour }
enum TemperatureUnit: String, Codable, CaseIterable { case celsius, fahrenheit }
enum WindUnit: String, Codable, CaseIterable { case kmh, mph, ms }

struct CustomTheme: Codable, Equatable {
    var top: UInt32 = 0x20304A
    var bottom: UInt32 = 0x0E1626
    var ink: UInt32 = 0xF5F1E8
    var accent: UInt32 = 0xFFB454
    var font: ThemeFont = .rounded
}

struct AppSettings: Codable, Equatable {
    var defaultTheme: ThemeID = .system
    var customTheme = CustomTheme()
    var place: Place?
    var hourStyle: HourStyle = .system
    var temperature: TemperatureUnit = .celsius
    var wind: WindUnit = .kmh
    var worldCities: [WorldCity] = [
        .init(name: "London", timeZone: "Europe/London"),
        .init(name: "New York", timeZone: "America/New_York"),
        .init(name: "Tokyo", timeZone: "Asia/Tokyo"),
        .init(name: "Sydney", timeZone: "Australia/Sydney"),
        .init(name: "San Francisco", timeZone: "America/Los_Angeles"),
        .init(name: "Dubai", timeZone: "Asia/Dubai"),
    ]
    var waterGoal = 8
    var focusMinutes = 25
    var shortBreakMinutes = 5
    var longBreakMinutes = 15
    var currencyBase = "EUR"
    var currencies = ["USD", "GBP", "CHF", "JPY"]
    var onboarded = false
}

// MARK: Personal data

struct TodoItem: Codable, Hashable, Identifiable {
    var id = UUID()
    var title: String
    var done = false
    var important = false
    var created = Date()
    var completedAt: Date?
}

struct Note: Codable, Hashable, Identifiable {
    var id = UUID()
    var title: String
    var body: String
    var modified = Date()
}

struct CountdownItem: Codable, Hashable, Identifiable {
    var id = UUID()
    var title: String
    var date: Date
    var symbol = "star.fill"
    var yearly = false

    /// The occurrence to show: yearly events roll over the day after they happen.
    func target(after now: Date, calendar: Calendar = .current) -> Date {
        guard yearly, date < calendar.startOfDay(for: now) else { return date }
        var parts = calendar.dateComponents([.month, .day, .hour, .minute], from: date)
        let year = calendar.component(.year, from: now)
        // 29 February becomes 1 March in common years.
        return [year, year + 1].lazy.compactMap { parts.year = $0; return calendar.date(from: parts) }
            .first { $0 >= calendar.startOfDay(for: now) } ?? date
    }

    func daysRemaining(from now: Date, calendar: Calendar = .current) -> Int {
        calendar.dateComponents([.day], from: calendar.startOfDay(for: now),
                                to: calendar.startOfDay(for: target(after: now, calendar: calendar))).day ?? 0
    }
}

extension Array where Element == CountdownItem {
    /// Nearest upcoming first; past one-off events go last.
    func sortedForDisplay(now: Date, calendar: Calendar = .current) -> [CountdownItem] {
        sorted {
            let a = $0.daysRemaining(from: now, calendar: calendar), b = $1.daysRemaining(from: now, calendar: calendar)
            return (a < 0 ? 1 : 0, abs(a)) < (b < 0 ? 1 : 0, abs(b))
        }
    }
}

/// Calendar day in local time, e.g. "2026-12-26". Used as a stable key for daily logs.
enum DayKey {
    static func make(_ date: Date, calendar: Calendar = .current) -> String {
        let c = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", c.year ?? 0, c.month ?? 0, c.day ?? 0)
    }
}

struct Habit: Codable, Hashable, Identifiable {
    var id = UUID()
    var name: String
    var symbol = "checkmark"
    var days: Set<String> = []

    func isDone(on date: Date, calendar: Calendar = .current) -> Bool {
        days.contains(DayKey.make(date, calendar: calendar))
    }

    mutating func toggle(on date: Date, calendar: Calendar = .current) {
        let key = DayKey.make(date, calendar: calendar)
        if days.remove(key) == nil { days.insert(key) }
    }

    /// Consecutive days up to today. A day that is not ticked *yet* does not break it.
    func streak(asOf now: Date, calendar: Calendar = .current) -> Int {
        var day = calendar.startOfDay(for: now)
        if !isDone(on: day, calendar: calendar) {
            day = calendar.date(byAdding: .day, value: -1, to: day)!
        }
        var count = 0
        while isDone(on: day, calendar: calendar) {
            count += 1
            day = calendar.date(byAdding: .day, value: -1, to: day)!
        }
        return count
    }
}

struct WaterLog: Codable, Equatable {
    var day = ""
    var glasses = 0

    func count(on date: Date) -> Int { day == DayKey.make(date) ? glasses : 0 }

    mutating func add(_ delta: Int, on date: Date) {
        glasses = max(0, count(on: date) + delta)
        day = DayKey.make(date)
    }
}

struct Counter: Codable, Hashable, Identifiable {
    var id = UUID()
    var name: String
    var value = 0
    var step = 1
}

struct PhotoItem: Codable, Hashable, Identifiable {
    var id = UUID()
    var caption: String
    var file: String { id.uuidString + ".jpg" }
}

struct LauncherApp: Codable, Hashable, Identifiable {
    var bundleID: String
    var name: String
    var path: String
    var id: String { bundleID }
    var iconFile: String { "icon-" + bundleID + ".png" }
}

struct Decision: Codable, Equatable {
    var dice = 0          // 0 = never rolled
    var coinHeads: Bool?
}

// MARK: Calendar data

struct EventItem: Codable, Hashable, Identifiable {
    var id: String
    var title: String
    var start: Date
    var end: Date
    var allDay: Bool
    var location: String?
    var color: UInt32
    var calendar: String
}

struct ReminderItem: Codable, Hashable, Identifiable {
    var id: String
    var title: String
    var due: Date?
    var hasTime: Bool
    var priority: Int
    var list: String
    var color: UInt32
}

struct AgendaCache: Codable, Equatable {
    var savedAt: Date
    var events: [EventItem]?
    var reminders: [ReminderItem]?
}

// MARK: Feed

/// State of anything that can fail to load, so views must handle each case.
enum Feed<Value> {
    case ready(Value, asOf: Date?)   // asOf is set when the value is older than normal
    case needsSetup
    case notDetermined
    case denied
    case failed(String)

    var value: Value? { if case .ready(let v, _) = self { return v } else { return nil } }
    var staleDate: Date? { if case .ready(_, let d) = self { return d } else { return nil } }
}

// MARK: Formatting

struct Fmt {
    var settings: AppSettings
    var zone: TimeZone = .current

    var uses24h: Bool {
        switch settings.hourStyle {
        case .twelve: false
        case .twentyFour: true
        case .system:
            !(DateFormatter.dateFormat(fromTemplate: "j", options: 0, locale: .current) ?? "H").contains("a")
        }
    }

    private func string(_ format: String, _ date: Date) -> String {
        let f = DateFormatter()
        f.locale = .current
        f.timeZone = zone
        f.dateFormat = format
        return f.string(from: date)
    }

    func time(_ d: Date) -> String { string(uses24h ? "HH:mm" : "h:mm a", d) }
    func clock(_ d: Date) -> String { string(uses24h ? "HH:mm" : "h:mm", d) }
    func hourDigits(_ d: Date) -> String { string(uses24h ? "HH" : "h", d) }
    func minuteDigits(_ d: Date) -> String { string("mm", d) }
    func meridiem(_ d: Date) -> String? { uses24h ? nil : string("a", d) }
    func hour(_ d: Date) -> String { string(uses24h ? "HH" : "ha", d).lowercased() }
    func weekday(_ d: Date) -> String { string("EEEE", d) }
    func shortWeekday(_ d: Date) -> String { string("EEE", d) }
    func month(_ d: Date) -> String { string("LLLL", d) }
    func shortMonth(_ d: Date) -> String { string("LLL", d) }
    func day(_ d: Date) -> String { string("d", d) }
    func year(_ d: Date) -> String { string("yyyy", d) }
    func template(_ t: String, _ d: Date) -> String {
        string(DateFormatter.dateFormat(fromTemplate: t, options: 0, locale: .current) ?? t, d)
    }

    func temp(_ celsius: Double) -> String {
        let v = settings.temperature == .celsius ? celsius : celsius * 9 / 5 + 32
        let r = Int(v.rounded())
        return "\(r)°"
    }

    func wind(_ kmh: Double) -> (value: String, unit: String) {
        switch settings.wind {
        case .kmh: ("\(Int(kmh.rounded()))", "km/h")
        case .mph: ("\(Int((kmh * 0.621371).rounded()))", "mph")
        case .ms: (String(format: "%.1f", kmh / 3.6), "m/s")
        }
    }

    static func bytes(_ n: Int64) -> String {
        let f = ByteCountFormatter()
        f.countStyle = .file
        f.allowedUnits = [.useGB, .useTB]
        return f.string(fromByteCount: n)
    }

    static func duration(_ t: TimeInterval) -> String {
        let s = Int(t.rounded(.up)); let h = s / 3600
        return h > 0 ? String(format: "%d:%02d:%02d", h, s / 60 % 60, s % 60) : String(format: "%d:%02d", s / 60, s % 60)
    }
}
