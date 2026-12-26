import Foundation

enum WidgetSize: String, Codable, CaseIterable, Identifiable {
    case small, medium, large, extraLarge
    var id: String { rawValue }
    /// Point sizes WidgetKit uses on macOS.
    var points: CGSize {
        switch self {
        case .small: CGSize(width: 170, height: 170)
        case .medium: CGSize(width: 364, height: 170)
        case .large: CGSize(width: 364, height: 382)
        case .extraLarge: CGSize(width: 756, height: 382)
        }
    }
    var letter: String { switch self { case .small: "S"; case .medium: "M"; case .large: "L"; case .extraLarge: "XL" } }
}

enum WidgetCategory: String, CaseIterable, Identifiable {
    case time = "Time", calendar = "Calendar", weather = "Weather & Sky", focus = "Focus"
    case system = "System", personal = "Personal"
    var id: String { rawValue }
    var symbol: String {
        switch self {
        case .time: "clock"; case .calendar: "calendar"; case .weather: "cloud.sun"; case .focus: "timer"
        case .system: "cpu"; case .personal: "person"
        }
    }
}

enum WidgetKind: String, CaseIterable, Identifiable {
    case digitalClock, analogClock, worldClock, wordClock
    case date, month, week, agenda, reminders
    case weather, hourly, daily, conditions, air, wind, sun, moon
    case timer, stopwatch, pomodoro, countdown, progress
    case battery, system, storage, mac
    case todo, notes, habits, water, counter, quote, word, photo, launcher, chance, rates, dashboard

    var id: String { rawValue }

    private typealias Info = (title: String, about: String, symbol: String, category: WidgetCategory, sizes: [WidgetSize])

    private var info: Info {
        switch self {
        case .digitalClock: ("Digital Clock", "The time in large numerals, inline or stacked.", "clock.fill", .time, [.small, .medium])
        case .analogClock: ("Analog Clock", "Three dial styles.", "clock", .time, [.small, .large])
        case .worldClock: ("World Clock", "Time and day offset in your cities.", "globe", .time, [.medium, .large])
        case .wordClock: ("Word Clock", "The time spelled out in a letter grid.", "textformat", .time, [.small, .large])
        case .date: ("Date", "Today, big and plain.", "calendar.day.timeline.left", .calendar, [.small])
        case .month: ("Month", "Month calendar, with your next events at medium size.", "calendar", .calendar, [.small, .medium, .large])
        case .week: ("Week", "Seven days with event counts.", "calendar.badge.clock", .calendar, [.medium])
        case .agenda: ("Up Next", "Upcoming events from Calendar.", "list.bullet.rectangle", .calendar, [.small, .medium, .large])
        case .reminders: ("Reminders", "Open reminders. Tick them off in place.", "checklist", .calendar, [.small, .medium, .large])
        case .weather: ("Weather", "Current conditions and today's range.", "cloud.sun.fill", .weather, [.small, .medium])
        case .hourly: ("Hourly Forecast", "Temperature curve and rain chance.", "chart.xyaxis.line", .weather, [.medium])
        case .daily: ("Daily Forecast", "The days ahead with temperature ranges.", "calendar.badge.exclamationmark", .weather, [.medium, .large])
        case .conditions: ("Conditions", "Feels like, humidity, wind, UV, pressure and rain.", "gauge.with.dots.needle.50percent", .weather, [.medium, .large])
        case .air: ("Air Quality", "US AQI and the main pollutants.", "aqi.medium", .weather, [.small, .medium])
        case .wind: ("Wind", "Direction, speed and gusts.", "wind", .weather, [.small])
        case .sun: ("Sunrise & Sunset", "Where the sun is on today's arc.", "sunrise.fill", .weather, [.small, .medium])
        case .moon: ("Moon", "Phase, illumination and the next full moon.", "moon.fill", .weather, [.small, .medium])
        case .timer: ("Timer", "Start and pause from the desktop. Three independent timers.", "timer", .focus, [.small, .medium])
        case .stopwatch: ("Stopwatch", "Start, stop and lap.", "stopwatch.fill", .focus, [.small, .medium])
        case .pomodoro: ("Pomodoro", "Focus sessions with short and long breaks.", "brain.head.profile", .focus, [.small, .medium])
        case .countdown: ("Countdown", "Days until something that matters.", "hourglass", .focus, [.small, .medium, .large])
        case .progress: ("Time Progress", "How much of the day, week, month or year has gone.", "circle.grid.3x3.fill", .focus, [.small, .medium, .large])
        case .battery: ("Battery", "Charge level and time remaining.", "battery.75percent", .system, [.small])
        case .system: ("System Load", "CPU and memory at the last refresh.", "cpu", .system, [.small, .medium])
        case .storage: ("Storage", "Space left on the startup disk.", "internaldrive", .system, [.small, .medium])
        case .mac: ("This Mac", "Chip, memory, macOS version and uptime.", "laptopcomputer", .system, [.medium])
        case .todo: ("To-Do", "Your list. Tick items in place.", "checkmark.circle", .personal, [.small, .medium, .large])
        case .notes: ("Note", "Pin a note to the desktop.", "note.text", .personal, [.small, .medium, .large])
        case .habits: ("Habits", "Daily habits with streaks.", "flame.fill", .personal, [.small, .medium, .large])
        case .water: ("Water", "Count glasses toward a daily goal.", "drop.fill", .personal, [.small])
        case .counter: ("Counter", "A tally you can tap.", "plusminus", .personal, [.small])
        case .quote: ("Quote", "A quotation for the day.", "quote.opening", .personal, [.small, .medium, .large])
        case .word: ("Word of the Day", "One good word and what it means.", "character.book.closed", .personal, [.small, .medium])
        case .photo: ("Photo", "One picture, or a daily rotation.", "photo.fill", .personal, [.small, .medium, .large])
        case .launcher: ("Launcher", "Open your favourite apps.", "square.grid.2x2.fill", .personal, [.small, .medium])
        case .chance: ("Dice & Coin", "Let chance decide.", "dice.fill", .personal, [.small])
        case .rates: ("Exchange Rates", "European Central Bank rates with a 30-day trend.", "eurosign.arrow.circlepath", .personal, [.small, .medium])
        case .dashboard: ("Dashboard", "Clock, weather, events and to-dos together.", "rectangle.3.group.fill", .time, [.large, .extraLarge])
        }
    }

    var title: String { info.title }
    var about: String { info.about }
    var symbol: String { info.symbol }
    var category: WidgetCategory { info.category }
    var sizes: [WidgetSize] { info.sizes }

    /// WidgetKit identifier. Never rename: placed widgets are bound to it.
    var kindID: String { "com.nidzo.deskwidgets." + rawValue }

    /// Section of the app a tap leads to.
    var appSection: String {
        switch self {
        case .todo: "todo"; case .notes: "notes"; case .habits: "habits"; case .countdown: "countdowns"
        case .photo: "photos"; case .launcher: "launcher"; case .counter: "counters"
        case .worldClock: "clocks"; case .weather, .hourly, .daily, .conditions, .air, .wind, .sun: "weather"
        case .agenda, .reminders, .week, .month: "permissions"
        case .pomodoro, .water, .timer: "focus"
        case .rates: "rates"
        default: "gallery"
        }
    }

    /// Shows what the user keeps in the app, or changes it from the widget.
    var needsStore: Bool {
        switch self {
        case .todo, .notes, .habits, .water, .counter, .photo, .launcher, .chance, .countdown, .timer, .stopwatch, .pomodoro: true
        default: false
        }
    }

    static func of(_ c: WidgetCategory) -> [WidgetKind] { allCases.filter { $0.category == c } }
}

enum ClockFace: String, Codable, CaseIterable { case ticks, numerals, minimal }

/// Per-widget configuration, resolved to plain values.
struct WidgetOptions {
    var theme: ThemeID?            // nil = the app's default
    var place: Place?              // nil = the app's city
    var stacked = false
    var seconds = false
    var face: ClockFace = .ticks
    var slot = 1
    var minutes: Int?
    var span: ProgressSpan = .year
    var itemID: String?            // note, countdown, counter, photo or launcher app
    var base: String?
}
