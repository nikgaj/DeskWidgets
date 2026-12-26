import EventKit
import SwiftUI
import UserNotifications

/// Grouped form with a preview of the widgets it affects.
struct Pane<Content: View>: View {
    var preview: [(WidgetKind, WidgetSize)] = []
    @ViewBuilder var content: () -> Content
    var body: some View {
        HStack(alignment: .top, spacing: 0) {
            Form(content: content).formStyle(.grouped).frame(minWidth: 380, maxWidth: 620)
            if !preview.isEmpty {
                ScrollView {
                    VStack(spacing: 18) {
                        ForEach(preview.indices, id: \.self) { i in LivePreview(kind: preview[i].0, size: preview[i].1, theme: nil, sample: false).shadow(color: .black.opacity(0.12), radius: 8, y: 3) }
                    }
                    .padding(20)
                }
                .frame(maxWidth: .infinity)
            }
        }
    }
}

struct WeatherSettings: View {
    @EnvironmentObject var model: AppModel
    @State private var query = ""
    @State private var results: [Place] = []
    @State private var message: String?

    var body: some View {
        Pane(preview: [(.weather, .small), (.daily, .medium), (.sun, .small)]) {
            SwiftUI.Section("City") {
                if let p = model.settings.place {
                    LabeledContent(p.name, value: p.region)
                } else {
                    Text("No city chosen. Weather and sun widgets stay empty until you pick one.").foregroundStyle(.secondary)
                }
                TextField("Search", text: $query, prompt: Text("City or postcode"))
                ForEach(results) { p in
                    Button {
                        model.edit(.settings) { $0.place = p }
                        query = ""; results = []
                    } label: {
                        VStack(alignment: .leading) { Text(p.name); Text(p.region).font(.caption).foregroundStyle(.secondary) }
                            .frame(maxWidth: .infinity, alignment: .leading).contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
                if let message { Text(message).foregroundStyle(.secondary) }
            }
            SwiftUI.Section("Units") {
                Picker("Temperature", selection: model.setting(\.temperature)) { Text("Celsius").tag(TemperatureUnit.celsius); Text("Fahrenheit").tag(TemperatureUnit.fahrenheit) }
                Picker("Wind", selection: model.setting(\.wind)) { Text("km/h").tag(WindUnit.kmh); Text("mph").tag(WindUnit.mph); Text("m/s").tag(WindUnit.ms) }
            }
            SwiftUI.Section {
                Link("Weather data by Open-Meteo.com (CC BY 4.0)", destination: URL(string: "https://open-meteo.com/")!)
            } footer: {
                Text("The coordinates of your city are sent to Open-Meteo to get the forecast. Your location is never read.").foregroundStyle(.secondary)
            }
        }
        .task(id: query) {
            message = nil
            guard query.count >= 2 else { results = []; return }
            try? await Task.sleep(for: .milliseconds(350))
            guard !Task.isCancelled else { return }
            do {
                let r = try await OpenMeteo.search(query)
                guard !Task.isCancelled else { return }
                results = r
                if r.isEmpty { message = "No place found for “\(query)”." }
            } catch {
                if !Task.isCancelled { results = []; message = RemoteCache.describe(error) + ". Try again when you're online." }
            }
        }
    }
}

struct ClockSettings: View {
    @EnvironmentObject var model: AppModel
    @State private var query = ""

    private var matches: [WorldCity] {
        guard query.count >= 2 else { return [] }
        return TimeZone.knownTimeZoneIdentifiers.filter { $0.contains("/") }
            .map { WorldCity(name: $0.split(separator: "/").last!.replacingOccurrences(of: "_", with: " "), timeZone: $0) }
            .filter { $0.name.localizedCaseInsensitiveContains(query) }.prefix(8).map { $0 }
    }

    var body: some View {
        Pane(preview: [(.worldClock, .medium), (.worldClock, .large)]) {
            SwiftUI.Section {
                Picker("Time format", selection: model.setting(\.hourStyle)) {
                    Text("Same as system").tag(HourStyle.system); Text("12-hour").tag(HourStyle.twelve); Text("24-hour").tag(HourStyle.twentyFour)
                }
            }
            SwiftUI.Section {
                List {
                    ForEach(model.settings.worldCities) { c in
                        HStack {
                            Text(c.name); Spacer()
                            Text(WorldClockView.offset(c.zone, at: Date())).foregroundStyle(.secondary)
                            RemoveButton { model.edit(.settings) { $0.worldCities.removeAll { $0.id == c.id } } }
                        }
                    }
                    .onMove { from, to in model.edit(.settings) { $0.worldCities.move(fromOffsets: from, toOffset: to) } }
                }
                TextField("Add a city", text: $query, prompt: Text("Berlin, Singapore, Chicago"))
                ForEach(matches) { m in
                    Button { if !model.settings.worldCities.contains(m) { model.edit(.settings) { $0.worldCities.append(m) } }; query = "" } label: {
                        HStack { Text(m.name); Spacer(); Text(m.timeZone).foregroundStyle(.secondary) }.contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            } header: { Text("Cities") } footer: {
                Text("Drag to reorder. Medium shows the first four, large the first six.").foregroundStyle(.secondary)
            }
        }
    }
}

struct PermissionSettings: View {
    @EnvironmentObject var model: AppModel
    @State private var notifications: UNAuthorizationStatus = .notDetermined

    var body: some View {
        Pane(preview: [(.agenda, .medium), (.reminders, .medium), (.week, .medium)]) {
            SwiftUI.Section {
                row("Calendar", "Up Next, Month, Week and Dashboard", EventAccess.status(.event), "Privacy_Calendars") { await model.request(.event) }
                row("Reminders", "Lets you tick reminders off from the widget", EventAccess.status(.reminder), "Privacy_Reminders") { await model.request(.reminder) }
            } footer: {
                Text("Events and reminders stay on this Mac. While DeskWidgets is open it keeps a copy of the next two weeks in its private folder, for the widgets.").foregroundStyle(.secondary)
            }
            SwiftUI.Section {
                HStack {
                    VStack(alignment: .leading) { Text("Notifications"); Text("A sound when a timer or Pomodoro session ends").font(.caption).foregroundStyle(.secondary) }
                    Spacer()
                    switch notifications {
                    case .notDetermined:
                        Button("Allow…") { Task { _ = try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]); await check() } }
                    case .denied: Button("Open Settings") { open("com.apple.Notifications-Settings.extension") }
                    default: Label("Allowed", systemImage: "checkmark.circle.fill").foregroundStyle(.green)
                    }
                }
            }
        }
        .task { await check() }
    }

    private func check() async { notifications = await UNUserNotificationCenter.current().notificationSettings().authorizationStatus }
    private func open(_ pane: String) { NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:" + pane)!) }

    private func row(_ name: String, _ why: String, _ s: EKAuthorizationStatus, _ pane: String, _ ask: @escaping () async -> Void) -> some View {
        HStack {
            VStack(alignment: .leading) { Text(name); Text(why).font(.caption).foregroundStyle(.secondary) }
            Spacer()
            switch s {
            case .fullAccess: Label("Allowed", systemImage: "checkmark.circle.fill").foregroundStyle(.green)
            case .notDetermined: Button("Allow…") { Task { await ask() } }
            default: Button("Open Settings") { open("com.apple.preference.security?" + pane) }
            }
        }
    }
}

struct FocusSettings: View {
    @EnvironmentObject var model: AppModel
    var body: some View {
        Pane(preview: [(.pomodoro, .medium), (.timer, .medium), (.water, .small)]) {
            SwiftUI.Section("Pomodoro") {
                Stepper("Focus: \(model.settings.focusMinutes) min", value: model.setting(\.focusMinutes), in: 5...120, step: 5)
                Stepper("Short break: \(model.settings.shortBreakMinutes) min", value: model.setting(\.shortBreakMinutes), in: 1...30)
                Stepper("Long break: \(model.settings.longBreakMinutes) min", value: model.setting(\.longBreakMinutes), in: 5...60, step: 5)
            }
            SwiftUI.Section("Water") { Stepper("Daily goal: \(model.settings.waterGoal) glasses", value: model.setting(\.waterGoal), in: 1...20) }
            SwiftUI.Section {
                Button("Allow sounds when a timer ends") { model.section = .permissions }.buttonStyle(.link)
            }
        }
    }
}

struct RateSettings: View {
    @EnvironmentObject var model: AppModel
    var body: some View {
        Pane(preview: [(.rates, .medium), (.rates, .small)]) {
            SwiftUI.Section {
                Picker("Base", selection: model.setting(\.currencyBase)) { ForEach(RatesReport.supported, id: \.self) { Text(label($0)).tag($0) } }
            }
            SwiftUI.Section {
                ForEach(model.settings.currencies, id: \.self) { code in
                    HStack { Text(label(code)); Spacer(); RemoveButton { model.edit(.settings) { $0.currencies.removeAll { $0 == code } } } }
                }
                Menu("Add currency") {
                    ForEach(RatesReport.supported.filter { !model.settings.currencies.contains($0) }, id: \.self) { code in
                        Button(label(code)) { model.edit(.settings) { $0.currencies.append(code) } }
                    }
                }
                .fixedSize()
            } header: { Text("Shown") } footer: {
                Text("The widget shows the first four. Reference rates from the European Central Bank through frankfurter.dev, published once each working day.").foregroundStyle(.secondary)
            }
        }
    }
    private func label(_ c: String) -> String { Locale.current.localizedString(forCurrencyCode: c).map { "\(c), \($0)" } ?? c }
}

struct RemoveButton: View {
    var action: () -> Void
    var body: some View {
        Button(action: action) { Image(systemName: "minus.circle").foregroundStyle(.secondary) }.buttonStyle(.plain).help("Remove").accessibilityLabel("Remove")
    }
}

struct HelpView: View {
    var body: some View {
        Form {
            SwiftUI.Section("Add a widget") {
                step(1, "Right-click an empty part of the desktop and choose Edit Widgets.")
                step(2, "Pick DeskWidgets in the list on the left.")
                step(3, "Drag a widget to the desktop, or to Notification Center at the right edge of the screen.")
                step(4, "To change its theme, city or other options, right-click the widget and choose Edit.")
            }
            SwiftUI.Section("What macOS limits") {
                note("System readings are snapshots", "macOS decides when a widget may refresh, roughly every 15 minutes at best. Battery and System Load show the time of their reading. Click it to refresh now.")
                note("Clocks move by the minute", "Widgets can't animate a second hand. The digital clock can show running seconds; turn that on when you edit it.")
                note("Colours fade behind windows", "By default macOS dims desktop widgets while a window is in use. Change it in System Settings, Desktop & Dock, Widgets.")
                note("No typing in widgets", "Add to-dos, notes and habits here. Ticking and counting works in the widget.")
            }
        }
        .formStyle(.grouped)
    }
    private func step(_ n: Int, _ s: String) -> some View { Label { Text(s) } icon: { Image(systemName: "\(n).circle.fill").foregroundStyle(.tint) } }
    private func note(_ a: String, _ b: String) -> some View {
        VStack(alignment: .leading, spacing: 2) { Text(a).font(.headline); Text(b).foregroundStyle(.secondary) }
    }
}
