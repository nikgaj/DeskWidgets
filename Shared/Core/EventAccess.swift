import EventKit
import Foundation

enum EventAccess {
    static func status(_ type: EKEntityType) -> EKAuthorizationStatus { EKEventStore.authorizationStatus(for: type) }

    private static func hex(_ c: CGColor?) -> UInt32 {
        guard let c = c?.converted(to: CGColorSpace(name: CGColorSpace.sRGB)!, intent: .defaultIntent, options: nil),
              let p = c.components, p.count >= 3 else { return 0x8E8E93 }
        func b(_ v: CGFloat) -> UInt32 { UInt32(max(0, min(255, (v * 255).rounded()))) }
        return b(p[0]) << 16 | b(p[1]) << 8 | b(p[2])
    }

    private static func closed<T>(_ status: EKAuthorizationStatus) -> Feed<T> {
        status == .notDetermined ? .notDetermined : .denied
    }

    static func readEvents(from: Date, days: Int, calendar: Calendar = .current) -> Feed<[EventItem]> {
        let s = status(.event)
        guard s == .fullAccess else { return closed(s) }
        let store = EKEventStore()
        let start = calendar.startOfDay(for: from)
        let end = calendar.date(byAdding: .day, value: days, to: start)!
        let events = store.events(matching: store.predicateForEvents(withStart: start, end: end, calendars: nil))
        return .ready(events.filter { $0.status != .canceled }.map {
            EventItem(id: ($0.eventIdentifier ?? UUID().uuidString) + "\($0.startDate.timeIntervalSince1970)",
                      title: $0.title ?? "Untitled", start: $0.startDate, end: $0.endDate, allDay: $0.isAllDay,
                      location: $0.location?.split(separator: "\n").first.map(String.init),
                      color: hex($0.calendar?.cgColor), calendar: $0.calendar?.title ?? "")
        }.sorted { ($0.start, $0.title) < ($1.start, $1.title) }, asOf: nil)
    }

    static func readReminders() async -> Feed<[ReminderItem]> {
        let s = status(.reminder)
        guard s == .fullAccess else { return closed(s) }
        let store = EKEventStore()
        let predicate = store.predicateForIncompleteReminders(withDueDateStarting: nil, ending: nil, calendars: nil)
        let items: [ReminderItem] = await withCheckedContinuation { done in
            store.fetchReminders(matching: predicate) { list in
                done.resume(returning: (list ?? []).map {
                    ReminderItem(id: $0.calendarItemIdentifier, title: $0.title ?? "Untitled",
                                 due: $0.dueDateComponents.flatMap { Calendar.current.date(from: $0) },
                                 hasTime: $0.dueDateComponents?.hour != nil, priority: $0.priority,
                                 list: $0.calendar?.title ?? "", color: hex($0.calendar?.cgColor))
                })
            }
        }
        return .ready(items.sorted {
            ($0.due ?? .distantFuture, $0.priority == 0 ? 10 : $0.priority, $0.title)
                < ($1.due ?? .distantFuture, $1.priority == 0 ? 10 : $1.priority, $1.title)
        }, asOf: nil)
    }

    static func complete(reminder id: String) throws {
        let store = EKEventStore()
        guard let r = store.calendarItem(withIdentifier: id) as? EKReminder else { return }
        r.isCompleted = true
        try store.save(r, commit: true)
    }

    // The extension reads EventKit itself. If macOS ever refuses it while the app
    // is allowed, it falls back to the copy the app saved, labelled with its age.

    static func events(from: Date, days: Int, store: Store = .shared) -> Feed<[EventItem]> {
        let live = readEvents(from: from, days: days)
        if case .notDetermined = live, let c = store.load(.agendaCache), let e = c.events { return .ready(e, asOf: c.savedAt) }
        return live
    }

    static func reminders(store: Store = .shared) async -> Feed<[ReminderItem]> {
        let live = await readReminders()
        if case .notDetermined = live, let c = store.load(.agendaCache), let r = c.reminders { return .ready(r, asOf: c.savedAt) }
        return live
    }

    /// Called by the app only.
    static func refreshCache(store: Store = .shared) async {
        let events = readEvents(from: Date(), days: 14).value
        let reminders = await readReminders().value.map { Array($0.prefix(60)) }
        store.save(.agendaCache, events == nil && reminders == nil ? nil : AgendaCache(savedAt: Date(), events: events, reminders: reminders))
    }
}
