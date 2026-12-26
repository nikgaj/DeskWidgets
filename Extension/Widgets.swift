import SwiftUI
import WidgetKit

struct DeskEntry: TimelineEntry {
    let date: Date
    let options: WidgetOptions
    let data: WidgetData
}

/// One provider serves every widget; the kind decides what is loaded and when it refreshes.
struct DeskProvider<Config: DeskIntent>: AppIntentTimelineProvider {
    let kind: WidgetKind

    func placeholder(in context: Context) -> DeskEntry {
        DeskEntry(date: Date(), options: WidgetOptions(), data: SampleData.make())
    }

    func snapshot(for configuration: Config, in context: Context) async -> DeskEntry {
        var data = await DataLoader.load(kind, configuration.options, cacheOnly: context.isPreview)
        if context.isPreview { data = SampleData.gallery(kind, real: data) }
        return DeskEntry(date: Date(), options: configuration.options, data: data)
    }

    func timeline(for configuration: Config, in context: Context) async -> Timeline<DeskEntry> {
        let options = configuration.options, now = Date()
        let data = await DataLoader.load(kind, options, now: now)
        let plan = TimelinePlanner.plan(kind, data, now: now)
        return Timeline(entries: plan.dates.map { DeskEntry(date: $0, options: options, data: data) }, policy: .after(plan.reload))
    }
}

struct DeskWidgetView: View {
    @Environment(\.widgetFamily) private var family
    @Environment(\.colorScheme) private var scheme
    let kind: WidgetKind
    let entry: DeskEntry

    private var size: WidgetSize {
        switch family {
        case .systemSmall: .small
        case .systemMedium: .medium
        case .systemLarge: .large
        case .systemExtraLarge: .extraLarge
        default: .small
        }
    }

    var body: some View {
        let c = Ctx(kind: kind, size: size, date: entry.date, options: entry.options, data: entry.data)
        let view = WidgetContent(c: c)
            .containerBackground(for: .widget) { ThemeBackground(theme: WidgetContent.theme(c, dark: scheme == .dark)) }
        // The small launcher sets its own URL to open the chosen app.
        if kind == .launcher && size == .small && !entry.data.launcher.isEmpty { view } else {
            view.widgetURL(URL(string: "deskwidgets://open/\(kind.appSection)"))
        }
    }
}

func deskConfiguration<Config: DeskIntent>(_ kind: WidgetKind, _ config: Config.Type) -> some WidgetConfiguration {
    AppIntentConfiguration(kind: kind.kindID, intent: config, provider: DeskProvider<Config>(kind: kind)) {
        DeskWidgetView(kind: kind, entry: $0)
    }
    .configurationDisplayName(kind.title)
    .description(kind.about)
    .supportedFamilies(kind.sizes.map {
        switch $0 { case .small: .systemSmall; case .medium: .systemMedium; case .large: .systemLarge; case .extraLarge: .systemExtraLarge }
    })
    .contentMarginsDisabled()
}

struct DigitalClockWidget: Widget { var body: some WidgetConfiguration { deskConfiguration(.digitalClock, DigitalClockConfig.self) } }
struct AnalogClockWidget: Widget { var body: some WidgetConfiguration { deskConfiguration(.analogClock, AnalogClockConfig.self) } }
struct WorldClockWidget: Widget { var body: some WidgetConfiguration { deskConfiguration(.worldClock, ThemeConfig.self) } }
struct WordClockWidget: Widget { var body: some WidgetConfiguration { deskConfiguration(.wordClock, ThemeConfig.self) } }
struct DashboardWidget: Widget { var body: some WidgetConfiguration { deskConfiguration(.dashboard, WeatherConfig.self) } }
struct DateWidget: Widget { var body: some WidgetConfiguration { deskConfiguration(.date, ThemeConfig.self) } }
struct MonthWidget: Widget { var body: some WidgetConfiguration { deskConfiguration(.month, ThemeConfig.self) } }
struct WeekWidget: Widget { var body: some WidgetConfiguration { deskConfiguration(.week, ThemeConfig.self) } }
struct AgendaWidget: Widget { var body: some WidgetConfiguration { deskConfiguration(.agenda, ThemeConfig.self) } }
struct RemindersWidget: Widget { var body: some WidgetConfiguration { deskConfiguration(.reminders, ThemeConfig.self) } }
struct WeatherWidget: Widget { var body: some WidgetConfiguration { deskConfiguration(.weather, WeatherConfig.self) } }
struct HourlyWidget: Widget { var body: some WidgetConfiguration { deskConfiguration(.hourly, WeatherConfig.self) } }
struct DailyWidget: Widget { var body: some WidgetConfiguration { deskConfiguration(.daily, WeatherConfig.self) } }
struct ConditionsWidget: Widget { var body: some WidgetConfiguration { deskConfiguration(.conditions, WeatherConfig.self) } }
struct AirWidget: Widget { var body: some WidgetConfiguration { deskConfiguration(.air, WeatherConfig.self) } }
struct WindWidget: Widget { var body: some WidgetConfiguration { deskConfiguration(.wind, WeatherConfig.self) } }
struct SunWidget: Widget { var body: some WidgetConfiguration { deskConfiguration(.sun, WeatherConfig.self) } }
struct MoonWidget: Widget { var body: some WidgetConfiguration { deskConfiguration(.moon, ThemeConfig.self) } }
struct TimerWidget: Widget { var body: some WidgetConfiguration { deskConfiguration(.timer, TimerConfig.self) } }
struct StopwatchWidget: Widget { var body: some WidgetConfiguration { deskConfiguration(.stopwatch, ThemeConfig.self) } }
struct PomodoroWidget: Widget { var body: some WidgetConfiguration { deskConfiguration(.pomodoro, ThemeConfig.self) } }
struct CountdownWidget: Widget { var body: some WidgetConfiguration { deskConfiguration(.countdown, CountdownConfig.self) } }
struct ProgressWidget: Widget { var body: some WidgetConfiguration { deskConfiguration(.progress, ProgressConfig.self) } }
struct BatteryWidget: Widget { var body: some WidgetConfiguration { deskConfiguration(.battery, ThemeConfig.self) } }
struct SystemWidget: Widget { var body: some WidgetConfiguration { deskConfiguration(.system, ThemeConfig.self) } }
struct StorageWidget: Widget { var body: some WidgetConfiguration { deskConfiguration(.storage, ThemeConfig.self) } }
struct MacWidget: Widget { var body: some WidgetConfiguration { deskConfiguration(.mac, ThemeConfig.self) } }
struct TodoWidget: Widget { var body: some WidgetConfiguration { deskConfiguration(.todo, ThemeConfig.self) } }
struct NotesWidget: Widget { var body: some WidgetConfiguration { deskConfiguration(.notes, NoteConfig.self) } }
struct HabitsWidget: Widget { var body: some WidgetConfiguration { deskConfiguration(.habits, ThemeConfig.self) } }
struct WaterWidget: Widget { var body: some WidgetConfiguration { deskConfiguration(.water, ThemeConfig.self) } }
struct CounterWidget: Widget { var body: some WidgetConfiguration { deskConfiguration(.counter, CounterConfig.self) } }
struct QuoteWidget: Widget { var body: some WidgetConfiguration { deskConfiguration(.quote, ThemeConfig.self) } }
struct WordWidget: Widget { var body: some WidgetConfiguration { deskConfiguration(.word, ThemeConfig.self) } }
struct PhotoWidget: Widget { var body: some WidgetConfiguration { deskConfiguration(.photo, PhotoConfig.self) } }
struct LauncherWidget: Widget { var body: some WidgetConfiguration { deskConfiguration(.launcher, LauncherConfig.self) } }
struct ChanceWidget: Widget { var body: some WidgetConfiguration { deskConfiguration(.chance, ThemeConfig.self) } }
struct RatesWidget: Widget { var body: some WidgetConfiguration { deskConfiguration(.rates, RatesConfig.self) } }

// A bundle builder takes at most ten widgets, hence the groups.
struct TimeBundle: WidgetBundle {
    var body: some Widget {
        DigitalClockWidget()
        AnalogClockWidget()
        WorldClockWidget()
        WordClockWidget()
        DashboardWidget()
    }
}
struct CalendarBundle: WidgetBundle {
    var body: some Widget {
        DateWidget()
        MonthWidget()
        WeekWidget()
        AgendaWidget()
        RemindersWidget()
    }
}
struct WeatherBundle: WidgetBundle {
    var body: some Widget {
        WeatherWidget()
        HourlyWidget()
        DailyWidget()
        ConditionsWidget()
        AirWidget()
        WindWidget()
        SunWidget()
        MoonWidget()
    }
}
struct FocusBundle: WidgetBundle {
    var body: some Widget {
        TimerWidget()
        StopwatchWidget()
        PomodoroWidget()
        CountdownWidget()
        ProgressWidget()
    }
}
struct SystemBundle: WidgetBundle {
    var body: some Widget {
        BatteryWidget()
        SystemWidget()
        StorageWidget()
        MacWidget()
    }
}
struct PersonalBundle: WidgetBundle {
    var body: some Widget {
        TodoWidget()
        NotesWidget()
        HabitsWidget()
        WaterWidget()
        CounterWidget()
        QuoteWidget()
    }
}
struct ExtrasBundle: WidgetBundle {
    var body: some Widget {
        WordWidget()
        PhotoWidget()
        LauncherWidget()
        ChanceWidget()
        RatesWidget()
    }
}

@main
struct DeskWidgetsBundle: WidgetBundle {
    var body: some Widget {
        TimeBundle().body
        CalendarBundle().body
        WeatherBundle().body
        FocusBundle().body
        SystemBundle().body
        PersonalBundle().body
        ExtrasBundle().body
    }
}
