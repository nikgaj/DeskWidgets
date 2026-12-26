import Foundation

/// Countdown timer. Only absolute dates are stored, so the state stays right
/// even if no process runs while the timer does.
struct TimerState: Codable, Equatable {
    var duration: TimeInterval = 600
    var endsAt: Date?
    var pausedRemaining: TimeInterval?
    var presetMinutes: Int?     // the widget setting `duration` was taken from

    /// Applies the widget's configured length, unless the timer is in use or
    /// the length was changed with the −/+ buttons since.
    func applying(preset: Int?) -> TimerState {
        guard let preset, preset != presetMinutes, endsAt == nil, pausedRemaining == nil else { return self }
        return TimerState(duration: Double(min(1440, max(1, preset))) * 60, presetMinutes: preset)
    }

    enum Phase: Equatable { case idle, running, paused, finished }

    func phase(at now: Date) -> Phase {
        if let endsAt { return endsAt > now ? .running : .finished }
        return pausedRemaining == nil ? .idle : .paused
    }

    func remaining(at now: Date) -> TimeInterval {
        if let endsAt { return max(0, endsAt.timeIntervalSince(now)) }
        return pausedRemaining ?? duration
    }

    func progress(at now: Date) -> Double {
        duration > 0 ? min(1, max(0, 1 - remaining(at: now) / duration)) : 0
    }

    /// Start, pause, resume, or (when finished) go back to idle.
    mutating func toggle(at now: Date) {
        switch phase(at: now) {
        case .idle, .paused:
            endsAt = now.addingTimeInterval(remaining(at: now))
            pausedRemaining = nil
        case .running:
            pausedRemaining = remaining(at: now)
            endsAt = nil
        case .finished:
            reset()
        }
    }

    mutating func reset() { endsAt = nil; pausedRemaining = nil }

    mutating func adjust(minutes: Int, at now: Date) {
        guard phase(at: now) == .idle else { return }
        duration = min(24 * 3600, max(60, duration + Double(minutes) * 60))
    }
}

struct StopwatchState: Codable, Equatable {
    var startedAt: Date?          // virtual start: now - elapsed
    var accumulated: TimeInterval = 0
    var laps: [TimeInterval] = [] // cumulative elapsed time at each lap

    var isRunning: Bool { startedAt != nil }
    func elapsed(at now: Date) -> TimeInterval {
        startedAt.map { max(0, now.timeIntervalSince($0)) } ?? accumulated
    }

    mutating func toggle(at now: Date) {
        if isRunning {
            accumulated = elapsed(at: now)
            startedAt = nil
        } else {
            startedAt = now.addingTimeInterval(-accumulated)
        }
    }

    mutating func lapOrReset(at now: Date) {
        if isRunning { laps.append(elapsed(at: now)) } else { self = StopwatchState() }
    }

    /// Duration of each lap, newest first.
    var splits: [(number: Int, time: TimeInterval)] {
        laps.enumerated().map { i, t in (i + 1, t - (i == 0 ? 0 : laps[i - 1])) }.reversed()
    }
}

struct PomodoroState: Codable, Equatable {
    enum Phase: String, Codable { case focus, shortBreak, longBreak
        var title: String {
            switch self { case .focus: "Focus"; case .shortBreak: "Short break"; case .longBreak: "Long break" }
        }
    }

    var phase: Phase = .focus
    var endsAt: Date?
    var pausedRemaining: TimeInterval?
    var completed = 0          // focus sessions finished on `day`
    var day = ""

    static func length(_ phase: Phase, _ s: AppSettings) -> TimeInterval {
        let minutes = switch phase {
        case .focus: s.focusMinutes
        case .shortBreak: s.shortBreakMinutes
        case .longBreak: s.longBreakMinutes
        }
        return Double(minutes) * 60
    }

    var isRunning: Bool { endsAt != nil }

    /// Credits a session that ended while nothing was running, then waits
    /// in the next phase until the user starts it.
    func resolved(at now: Date, settings: AppSettings, calendar: Calendar = .current) -> PomodoroState {
        var s = self
        if let end = endsAt, end <= now { s.advance(endedAt: end, calendar: calendar) }
        let today = DayKey.make(now, calendar: calendar)
        if s.day != today { s.day = today; s.completed = 0 }
        return s
    }

    private mutating func advance(endedAt end: Date, calendar: Calendar) {
        let key = DayKey.make(end, calendar: calendar)
        if day != key { day = key; completed = 0 }
        if phase == .focus {
            completed += 1
            phase = completed % 4 == 0 ? .longBreak : .shortBreak
        } else {
            phase = .focus
        }
        endsAt = nil
        pausedRemaining = nil
    }

    func remaining(at now: Date, settings: AppSettings) -> TimeInterval {
        if let endsAt { return max(0, endsAt.timeIntervalSince(now)) }
        return pausedRemaining ?? Self.length(phase, settings)
    }

    func progress(at now: Date, settings: AppSettings) -> Double {
        let total = Self.length(phase, settings)
        return total > 0 ? min(1, max(0, 1 - remaining(at: now, settings: settings) / total)) : 0
    }

    mutating func toggle(at now: Date, settings: AppSettings) {
        self = resolved(at: now, settings: settings)
        if isRunning {
            pausedRemaining = remaining(at: now, settings: settings)
            endsAt = nil
        } else {
            endsAt = now.addingTimeInterval(remaining(at: now, settings: settings))
            pausedRemaining = nil
        }
    }

    /// Skipping a focus session does not count it as completed.
    mutating func skip(at now: Date, settings: AppSettings) {
        self = resolved(at: now, settings: settings)
        phase = phase == .focus ? .shortBreak : .focus
        endsAt = nil
        pausedRemaining = nil
    }

    mutating func reset(at now: Date, settings: AppSettings) {
        self = resolved(at: now, settings: settings)
        phase = .focus
        endsAt = nil
        pausedRemaining = nil
    }
}
