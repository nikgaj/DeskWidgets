import AppKit
import EventKit
import SwiftUI
import UserNotifications
import WidgetKit

enum Section: String, CaseIterable, Identifiable {
    case gallery, themes, help
    case weather, clocks, permissions, focus, rates
    case todo, habits, notes, countdowns, counters, photos, launcher
    var id: String { rawValue }

    static let library: [Section] = [.gallery, .themes, .help]
    static let content: [Section] = [.todo, .habits, .notes, .countdowns, .counters, .photos, .launcher]
    static let sources: [Section] = [.weather, .clocks, .permissions, .focus, .rates]

    var title: String {
        switch self {
        case .gallery: "Widgets"; case .themes: "Themes"; case .help: "Add to desktop"
        case .weather: "Weather & units"; case .clocks: "World clocks"; case .permissions: "Calendar & reminders"
        case .focus: "Focus & water"; case .rates: "Currencies"
        case .todo: "To-do"; case .habits: "Habits"; case .notes: "Notes"; case .countdowns: "Countdowns"
        case .counters: "Counters"; case .photos: "Photos"; case .launcher: "Launcher"
        }
    }
    var symbol: String {
        switch self {
        case .gallery: "square.grid.2x2"; case .themes: "paintpalette"; case .help: "questionmark.circle"
        case .weather: "cloud.sun"; case .clocks: "globe"; case .permissions: "calendar"; case .focus: "timer"; case .rates: "eurosign"
        case .todo: "checkmark.circle"; case .habits: "flame"; case .notes: "note.text"; case .countdowns: "hourglass"
        case .counters: "plusminus"; case .photos: "photo"; case .launcher: "square.grid.3x3"
        }
    }
}

@MainActor
final class AppModel: ObservableObject {
    static let shared = AppModel()

    @Published var section: Section? = .gallery
    @Published var settings = AppSettings()
    @Published var todos: [TodoItem] = []
    @Published var habits: [Habit] = []
    @Published var notes: [Note] = []
    @Published var countdowns: [CountdownItem] = []
    @Published var counters: [Counter] = []
    @Published var photos: [PhotoItem] = []
    @Published var launcher: [LauncherApp] = []
    /// Bumped whenever shared data changes, so previews reload.
    @Published var revision = 0

    let store = Store.shared
    var storageReady: Bool { Store.isShared }
    private var watcher: DispatchSourceFileSystemObject?
    private var pendingReload: Task<Void, Never>?
    private var pendingRefresh: Task<Void, Never>?

    private init() {
        pull()
        watch()
        // `DeskWidgets -section themes` opens on that page.
        if let s = UserDefaults.standard.string(forKey: "section").flatMap(Section.init) { section = s }
        NotificationCenter.default.addObserver(forName: .EKEventStoreChanged, object: nil, queue: .main) { _ in
            Task { @MainActor in await AppModel.shared.calendarChanged() }
        }
    }

    private func pull() {
        func set<T: Equatable>(_ path: ReferenceWritableKeyPath<AppModel, T>, _ v: T) { if self[keyPath: path] != v { self[keyPath: path] = v } }
        set(\.settings, store.load(.settings)); set(\.todos, store.load(.todos)); set(\.habits, store.load(.habits))
        set(\.notes, store.load(.notes)); set(\.countdowns, store.load(.countdowns)); set(\.counters, store.load(.counters))
        set(\.photos, store.load(.photos)); set(\.launcher, store.load(.launcher))
    }

    /// Widgets write to the same folder; atomic writes show up as directory events.
    private func watch() {
        let fd = open(store.directory.path, O_EVTONLY)
        guard fd >= 0 else { return }
        let w = DispatchSource.makeFileSystemObjectSource(fileDescriptor: fd, eventMask: .write, queue: .main)
        w.setEventHandler { MainActor.assumeIsolated { AppModel.shared.externalChange() } }
        w.setCancelHandler { close(fd) }
        w.resume()
        watcher = w
    }

    private func externalChange() {
        pendingRefresh?.cancel()
        pendingRefresh = Task {
            try? await Task.sleep(for: .milliseconds(60))
            guard !Task.isCancelled else { return }
            pull()
            revision += 1
        }
    }

    /// Edits one stored value and asks the affected widgets to redraw (debounced while typing).
    func edit<T: Codable>(_ key: Store.Key<T>, _ change: (inout T) -> Void) {
        store.update(key, change)
        pull()
        revision += 1
        pendingReload?.cancel()
        pendingReload = Task {
            try? await Task.sleep(for: .milliseconds(700))
            if !Task.isCancelled { WidgetReload.all() }
        }
    }

    func setting<V>(_ path: WritableKeyPath<AppSettings, V>) -> Binding<V> {
        Binding { self.settings[keyPath: path] } set: { v in self.edit(.settings) { $0[keyPath: path] = v } }
    }

    // MARK: Permissions

    func request(_ type: EKEntityType) async {
        let s = EKEventStore()
        _ = type == .event ? try? await s.requestFullAccessToEvents() : try? await s.requestFullAccessToReminders()
        await calendarChanged()
        WidgetReload.all()
    }

    func calendarChanged() async {
        await EventAccess.refreshCache()
        revision += 1
        WidgetReload.kinds(.agenda, .reminders, .month, .week, .dashboard)
    }

    // MARK: Photos and apps

    func addPhotos() {
        let p = NSOpenPanel()
        p.allowedContentTypes = [.image]
        p.allowsMultipleSelection = true
        p.prompt = "Add"
        guard p.runModal() == .OK else { return }
        for url in p.urls {
            let item = PhotoItem(caption: "")
            if Self.downsample(url, to: store.mediaURL(item.file), max: 1000) { edit(.photos) { $0.append(item) } }
        }
    }

    func remove(_ photo: PhotoItem) {
        try? FileManager.default.removeItem(at: store.mediaURL(photo.file))
        edit(.photos) { $0.removeAll { $0.id == photo.id } }
    }

    /// Widgets have a small memory limit, so only a reduced copy is stored.
    static func downsample(_ source: URL, to target: URL, max: Int) -> Bool {
        guard let s = CGImageSourceCreateWithURL(source as CFURL, nil),
              let image = CGImageSourceCreateThumbnailAtIndex(s, 0, [
                kCGImageSourceCreateThumbnailFromImageAlways: true, kCGImageSourceCreateThumbnailWithTransform: true,
                kCGImageSourceThumbnailMaxPixelSize: max] as CFDictionary),
              let d = CGImageDestinationCreateWithURL(target as CFURL, "public.jpeg" as CFString, 1, nil) else { return false }
        CGImageDestinationAddImage(d, image, [kCGImageDestinationLossyCompressionQuality: 0.85] as CFDictionary)
        return CGImageDestinationFinalize(d)
    }

    func addApps() {
        let p = NSOpenPanel()
        p.directoryURL = URL(filePath: "/Applications")
        p.allowedContentTypes = [.application]
        p.allowsMultipleSelection = true
        p.prompt = "Add"
        guard p.runModal() == .OK else { return }
        p.urls.forEach(addApp)
    }

    func addApp(_ url: URL) {
        guard let id = Bundle(url: url)?.bundleIdentifier, !launcher.contains(where: { $0.bundleID == id }) else { return }
        let app = LauncherApp(bundleID: id, name: FileManager.default.displayName(atPath: url.path).replacingOccurrences(of: ".app", with: ""), path: url.path)
        let icon = NSWorkspace.shared.icon(forFile: url.path)
        if let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: 256, pixelsHigh: 256, bitsPerSample: 8, samplesPerPixel: 4,
                                      hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0) {
            NSGraphicsContext.saveGraphicsState()
            NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
            icon.draw(in: NSRect(x: 0, y: 0, width: 256, height: 256))
            NSGraphicsContext.restoreGraphicsState()
            try? rep.representation(using: .png, properties: [:])?.write(to: store.mediaURL(app.iconFile))
        }
        edit(.launcher) { $0.append(app) }
    }

    // MARK: URLs from widgets

    /// `deskwidgets://launch?id=` only opens apps the user has put in the launcher,
    /// because any program or web page can call this scheme.
    func handle(_ url: URL) {
        guard url.scheme == "deskwidgets" else { return }
        if url.host() == "launch" {
            let id = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems?.first { $0.name == "id" }?.value
            guard let app = launcher.first(where: { $0.bundleID == id }) else { section = .launcher; return }
            let target = NSWorkspace.shared.urlForApplication(withBundleIdentifier: app.bundleID) ?? URL(filePath: app.path)
            NSWorkspace.shared.openApplication(at: target, configuration: .init()) { _, error in
                Task { @MainActor in if error == nil { NSApp.hide(nil) } else { self.section = .launcher } }
            }
        } else if url.host() == "open", let s = Section(rawValue: url.lastPathComponent) {
            section = s
        }
    }
}
