import Foundation

/// Location of the data shared by the app and the widget extension.
enum AppGroup {
    static let identifier: String =
        (Bundle.main.object(forInfoDictionaryKey: "DWAppGroup") as? String) ?? ""

    static let container: URL? = identifier.isEmpty
        ? nil
        : FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: identifier)

    /// Team-signed builds use the group container. Builds without a team (the Local
    /// configuration) can't, so they share a folder both sandboxes are entitled to.
    static let folder: URL? = {
        if let container { return container.appending(path: "Library/Application Support/DeskWidgets", directoryHint: .isDirectory) }
        guard let path = Bundle.main.object(forInfoDictionaryKey: "DWHomeFolder") as? String, !path.isEmpty,
              let home = getpwuid(getuid())?.pointee.pw_dir else { return nil }
        return URL(filePath: String(cString: home), directoryHint: .isDirectory).appending(path: path, directoryHint: .isDirectory)
    }()
}

/// Small JSON-file store. Each key is one file; writes are atomic, and
/// read-modify-write cycles hold a lock file because the app and the
/// extension are separate processes.
struct Store {
    let directory: URL

    static let shared: Store = {
        Store(directory: AppGroup.folder ?? FileManager.default.temporaryDirectory.appending(path: "DeskWidgets"))
    }()

    /// False when macOS keeps this process out of the shared folder.
    static var isShared: Bool {
        guard let f = AppGroup.folder else { return false }
        return (try? FileManager.default.contentsOfDirectory(atPath: f.path)) != nil && access(f.path, W_OK) == 0
    }

    init(directory: URL) {
        self.directory = directory
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try? FileManager.default.createDirectory(at: directory.appending(path: "media"), withIntermediateDirectories: true)
    }

    private func url(_ key: String) -> URL { directory.appending(path: key + ".json") }
    func mediaURL(_ name: String) -> URL { directory.appending(path: "media").appending(path: name) }

    func load<T: Codable>(_ key: Key<T>) -> T {
        guard let data = try? Data(contentsOf: url(key.name)),
              let value = try? JSONDecoder().decode(T.self, from: data) else { return key.fallback }
        return value
    }

    @discardableResult
    func save<T: Codable>(_ key: Key<T>, _ value: T) -> Bool {
        guard let data = try? JSONEncoder().encode(value) else { return false }
        return (try? data.write(to: url(key.name), options: .atomic)) != nil
    }

    @discardableResult
    func update<T: Codable>(_ key: Key<T>, _ change: (inout T) -> Void) -> T {
        withLock(key.name) {
            var value = load(key)
            change(&value)
            save(key, value)
            return value
        }
    }

    private func withLock<R>(_ name: String, _ body: () -> R) -> R {
        let fd = open(directory.appending(path: "." + name + ".lock").path, O_CREAT | O_RDWR, 0o600)
        guard fd >= 0 else { return body() }
        flock(fd, LOCK_EX)
        defer { flock(fd, LOCK_UN); close(fd) }
        return body()
    }

    struct Key<T: Codable> {
        let name: String
        let fallback: T
    }
}

extension Store.Key {
    static var settings: Store.Key<AppSettings> { .init(name: "settings", fallback: AppSettings()) }
    static var todos: Store.Key<[TodoItem]> { .init(name: "todos", fallback: []) }
    static var habits: Store.Key<[Habit]> { .init(name: "habits", fallback: []) }
    static var notes: Store.Key<[Note]> { .init(name: "notes", fallback: []) }
    static var countdowns: Store.Key<[CountdownItem]> { .init(name: "countdowns", fallback: []) }
    static var counters: Store.Key<[Counter]> { .init(name: "counters", fallback: []) }
    static var photos: Store.Key<[PhotoItem]> { .init(name: "photos", fallback: []) }
    static var launcher: Store.Key<[LauncherApp]> { .init(name: "launcher", fallback: []) }
    static var water: Store.Key<WaterLog> { .init(name: "water", fallback: WaterLog()) }
    static var timers: Store.Key<[Int: TimerState]> { .init(name: "timers", fallback: [:]) }
    static var stopwatch: Store.Key<StopwatchState> { .init(name: "stopwatch", fallback: StopwatchState()) }
    static var pomodoro: Store.Key<PomodoroState> { .init(name: "pomodoro", fallback: PomodoroState()) }
    static var decision: Store.Key<Decision> { .init(name: "decision", fallback: Decision()) }
    static var agendaCache: Store.Key<AgendaCache?> { .init(name: "agenda-cache", fallback: nil) }
}
