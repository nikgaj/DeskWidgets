import SwiftUI
import WidgetKit

struct Ctx {
    var kind: WidgetKind
    var size: WidgetSize
    var date: Date
    var options = WidgetOptions()
    var data = WidgetData()
}

/// The single entry point used by the extension, the app gallery and the tests.
struct WidgetContent: View {
    @Environment(\.colorScheme) private var scheme
    @Environment(\.widgetRenderingMode) private var mode
    var c: Ctx

    static func theme(_ c: Ctx, dark: Bool) -> Theme {
        .make(c.options.theme ?? c.data.settings.defaultTheme, dark: dark, custom: c.data.settings.customTheme)
    }

    var body: some View {
        let base = Self.theme(c, dark: scheme == .dark)
        let theme = mode == .fullColor ? base : base.monochrome
        Group {
            if c.data.blocked && c.kind.needsStore && !c.data.isSample {
                Notice(symbol: "externaldrive.badge.xmark", title: "Can't read your data", message: "macOS blocks this build from its shared folder. See the README.")
            } else { content }
        }
            .padding(c.kind == .photo ? 0 : 16)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .overlay(alignment: .bottomTrailing) {
                if c.data.isSample {
                    Text("Sample").font(.system(size: 8.5, weight: .semibold)).foregroundStyle(theme.ink.color)
                        .padding(.horizontal, 5).padding(.vertical, 2)
                        .background(theme.background.last!.color.opacity(0.85), in: Capsule())
                        .overlay(Capsule().strokeBorder(theme.ink.color.opacity(0.35), lineWidth: 0.7))
                        .padding(5)
                }
            }
            .environment(\.theme, theme)
            .environment(\.fmt, Fmt(settings: c.data.settings))
            .foregroundStyle(theme.ink.color)
    }

    @ViewBuilder private var content: some View {
        switch c.kind {
        case .digitalClock: DigitalClockView(c: c)
        case .analogClock: AnalogClockView(c: c)
        case .worldClock: WorldClockView(c: c)
        case .wordClock: WordClockView(c: c)
        case .date: DateView(c: c)
        case .month: MonthView(c: c)
        case .week: WeekView(c: c)
        case .agenda: AgendaView(c: c)
        case .reminders: RemindersView(c: c)
        case .weather: WeatherNowView(c: c)
        case .hourly: HourlyView(c: c)
        case .daily: DailyView(c: c)
        case .conditions: ConditionsView(c: c)
        case .air: AirView(c: c)
        case .wind: WindView(c: c)
        case .sun: SunView(c: c)
        case .moon: MoonView(c: c)
        case .timer: TimerView(c: c)
        case .stopwatch: StopwatchView(c: c)
        case .pomodoro: PomodoroView(c: c)
        case .countdown: CountdownView(c: c)
        case .progress: TimeProgressView(c: c)
        case .battery: BatteryView(c: c)
        case .system: SystemView(c: c)
        case .storage: StorageView(c: c)
        case .mac: MacView(c: c)
        case .todo: TodoView(c: c)
        case .notes: NoteView(c: c)
        case .habits: HabitsView(c: c)
        case .water: WaterView(c: c)
        case .counter: CounterView(c: c)
        case .quote: QuoteView(c: c)
        case .word: WordView(c: c)
        case .photo: PhotoView(c: c)
        case .launcher: LauncherView(c: c)
        case .chance: ChanceView(c: c)
        case .rates: RatesView(c: c)
        case .dashboard: DashboardView(c: c)
        }
    }
}

/// A widget drawn outside WidgetKit, at its real size.
struct WidgetPreviewCard: View {
    @Environment(\.colorScheme) private var scheme
    var c: Ctx

    var body: some View {
        WidgetContent(c: c)
            .frame(width: c.size.points.width, height: c.size.points.height)
            .background(ThemeBackground(theme: WidgetContent.theme(c, dark: scheme == .dark)))
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).strokeBorder(.primary.opacity(0.10), lineWidth: 0.75))
    }
}
