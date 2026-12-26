import AppIntents
import Foundation
import UserNotifications
import WidgetKit

/// Local notification for the end of a timer. Does nothing unless the user
/// has allowed notifications in the app.
enum Notifier {
    static func schedule(_ id: String, at date: Date?, title: String, body: String) async {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [id])
        guard let date, date > Date(), await center.notificationSettings().authorizationStatus == .authorized else { return }
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: max(1, date.timeIntervalSinceNow), repeats: false)
        try? await center.add(UNNotificationRequest(identifier: id, content: content, trigger: trigger))
    }
}

enum WidgetReload {
    static func kinds(_ kinds: WidgetKind...) { kinds.forEach { WidgetCenter.shared.reloadTimelines(ofKind: $0.kindID) } }
    static func all() { WidgetCenter.shared.reloadAllTimelines() }
}

// The buttons inside widgets. None of these is offered in Shortcuts.

struct ToggleTodoIntent: AppIntent {
    static let title: LocalizedStringResource = "Toggle To-Do"
    static let isDiscoverable = false
    @Parameter(title: "Item") var id: String
    init() {}
    init(_ id: UUID) { self.id = id.uuidString }

    func perform() async throws -> some IntentResult {
        Store.shared.update(.todos) { list in
            guard let i = list.firstIndex(where: { $0.id.uuidString == id }) else { return }
            list[i].done.toggle()
            list[i].completedAt = list[i].done ? Date() : nil
        }
        WidgetReload.kinds(.todo, .dashboard)
        return .result()
    }
}

struct ToggleHabitIntent: AppIntent {
    static let title: LocalizedStringResource = "Toggle Habit"
    static let isDiscoverable = false
    @Parameter(title: "Habit") var id: String
    init() {}
    init(_ id: UUID) { self.id = id.uuidString }

    func perform() async throws -> some IntentResult {
        Store.shared.update(.habits) { list in
            guard let i = list.firstIndex(where: { $0.id.uuidString == id }) else { return }
            list[i].toggle(on: Date())
        }
        WidgetReload.kinds(.habits)
        return .result()
    }
}

struct CompleteReminderIntent: AppIntent {
    static let title: LocalizedStringResource = "Complete Reminder"
    static let isDiscoverable = false
    @Parameter(title: "Reminder") var id: String
    init() {}
    init(_ id: String) { self.id = id }

    func perform() async throws -> some IntentResult {
        try EventAccess.complete(reminder: id)
        WidgetReload.kinds(.reminders)
        return .result()
    }
}

struct WaterIntent: AppIntent {
    static let title: LocalizedStringResource = "Log Water"
    static let isDiscoverable = false
    @Parameter(title: "Change") var delta: Int
    init() {}
    init(_ delta: Int) { self.delta = delta }

    func perform() async throws -> some IntentResult {
        Store.shared.update(.water) { $0.add(delta, on: Date()) }
        WidgetReload.kinds(.water)
        return .result()
    }
}

struct CounterIntent: AppIntent {
    static let title: LocalizedStringResource = "Change Counter"
    static let isDiscoverable = false
    @Parameter(title: "Counter") var id: String
    @Parameter(title: "Direction") var direction: Int
    init() {}
    init(_ id: UUID, _ direction: Int) { self.id = id.uuidString; self.direction = direction }

    func perform() async throws -> some IntentResult {
        Store.shared.update(.counters) { list in
            guard let i = list.firstIndex(where: { $0.id.uuidString == id }) else { return }
            list[i].value += direction * list[i].step
        }
        WidgetReload.kinds(.counter)
        return .result()
    }
}

enum TimerAction: String, AppEnum {
    case toggle, reset, plus, minus
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Timer Action"
    static let caseDisplayRepresentations: [TimerAction: DisplayRepresentation] = [
        .toggle: "Start or Pause", .reset: "Reset", .plus: "Add", .minus: "Subtract",
    ]
}

struct TimerIntent: AppIntent {
    static let title: LocalizedStringResource = "Control Timer"
    static let isDiscoverable = false
    @Parameter(title: "Slot") var slot: Int
    @Parameter(title: "Minutes") var minutes: Int?
    @Parameter(title: "Action") var action: TimerAction
    init() {}
    init(_ action: TimerAction, slot: Int, minutes: Int?) { self.action = action; self.slot = slot; self.minutes = minutes }

    func perform() async throws -> some IntentResult {
        let now = Date()
        let all = Store.shared.update(.timers) { all in
            var t = (all[slot] ?? TimerState()).applying(preset: minutes)
            let step = t.duration >= 1800 ? 5 : 1
            switch action {
            case .toggle: t.toggle(at: now)
            case .reset: t.reset()
            case .plus: t.adjust(minutes: step, at: now)
            case .minus: t.adjust(minutes: t.duration > 1800 ? -5 : -1, at: now)
            }
            all[slot] = t
        }
        let t = all[slot]
        await Notifier.schedule("timer-\(slot)", at: t?.endsAt, title: "Timer \(slot) finished",
                                body: "\(Fmt.duration(t?.duration ?? 0)) is up.")
        WidgetReload.kinds(.timer)
        return .result()
    }
}

struct StopwatchIntent: AppIntent {
    static let title: LocalizedStringResource = "Control Stopwatch"
    static let isDiscoverable = false
    @Parameter(title: "Toggle") var toggle: Bool
    init() {}
    init(toggle: Bool) { self.toggle = toggle }

    func perform() async throws -> some IntentResult {
        let now = Date()
        Store.shared.update(.stopwatch) { toggle ? $0.toggle(at: now) : $0.lapOrReset(at: now) }
        WidgetReload.kinds(.stopwatch)
        return .result()
    }
}

enum PomodoroAction: String, AppEnum {
    case toggle, skip, reset
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Pomodoro Action"
    static let caseDisplayRepresentations: [PomodoroAction: DisplayRepresentation] = [
        .toggle: "Start or Pause", .skip: "Skip", .reset: "Reset",
    ]
}

struct PomodoroIntent: AppIntent {
    static let title: LocalizedStringResource = "Control Pomodoro"
    static let isDiscoverable = false
    @Parameter(title: "Action") var action: PomodoroAction
    init() {}
    init(_ action: PomodoroAction) { self.action = action }

    func perform() async throws -> some IntentResult {
        let now = Date(), settings = Store.shared.load(.settings)
        let p = Store.shared.update(.pomodoro) {
            switch action {
            case .toggle: $0.toggle(at: now, settings: settings)
            case .skip: $0.skip(at: now, settings: settings)
            case .reset: $0.reset(at: now, settings: settings)
            }
        }
        await Notifier.schedule("pomodoro", at: p.endsAt, title: "\(p.phase.title) finished",
                                body: p.phase == .focus ? "Time for a break." : "Ready to focus again?")
        WidgetReload.kinds(.pomodoro)
        return .result()
    }
}

struct ChanceIntent: AppIntent {
    static let title: LocalizedStringResource = "Roll or Flip"
    static let isDiscoverable = false
    @Parameter(title: "Dice") var dice: Bool
    init() {}
    init(dice: Bool) { self.dice = dice }

    func perform() async throws -> some IntentResult {
        Store.shared.update(.decision) {
            if dice { $0.dice = Int.random(in: 1...6) } else { $0.coinHeads = Bool.random() }
        }
        WidgetReload.kinds(.chance)
        return .result()
    }
}

struct RefreshIntent: AppIntent {
    static let title: LocalizedStringResource = "Refresh Widget"
    static let isDiscoverable = false
    @Parameter(title: "Kind") var kind: String
    init() {}
    init(_ kind: WidgetKind) { self.kind = kind.rawValue }

    func perform() async throws -> some IntentResult {
        if let k = WidgetKind(rawValue: kind) { WidgetReload.kinds(k) }
        return .result()
    }
}
