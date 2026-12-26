import AppIntents
import WidgetKit

enum ThemeChoice: String, AppEnum {
    case appDefault, system, midnight, paper, aurora, terminal, sunset, forest, blueprint, bauhaus, sakura, graphite, synthwave, custom
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Theme"
    static let caseDisplayRepresentations: [ThemeChoice: DisplayRepresentation] = [
        .appDefault: "Same as app", .system: "System", .midnight: "Midnight", .paper: "Paper", .aurora: "Aurora",
        .terminal: "Terminal", .sunset: "Sunset", .forest: "Forest", .blueprint: "Blueprint", .bauhaus: "Bauhaus",
        .sakura: "Sakura", .graphite: "Graphite", .synthwave: "Synthwave", .custom: "My theme",
    ]
    var id: ThemeID? { ThemeID(rawValue: rawValue) }
}

/// What the generic provider needs from each configuration.
protocol DeskIntent: WidgetConfigurationIntent {
    var theme: ThemeChoice { get }
    func apply(to o: inout WidgetOptions)
}
extension DeskIntent {
    func apply(to o: inout WidgetOptions) {}
    var options: WidgetOptions {
        var o = WidgetOptions()
        o.theme = theme.id
        apply(to: &o)
        return o
    }
}

struct ThemeConfig: DeskIntent {
    static let title: LocalizedStringResource = "Widget"
    @Parameter(title: "Theme", default: .appDefault) var theme: ThemeChoice
}

struct DigitalClockConfig: DeskIntent {
    static let title: LocalizedStringResource = "Digital Clock"
    @Parameter(title: "Theme", default: .appDefault) var theme: ThemeChoice
    @Parameter(title: "Stack hours over minutes", default: false) var stacked: Bool
    @Parameter(title: "Show seconds", default: false) var seconds: Bool
    func apply(to o: inout WidgetOptions) { o.stacked = stacked; o.seconds = seconds && !stacked }
}

enum FaceChoice: String, AppEnum {
    case ticks, numerals, minimal
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Dial"
    static let caseDisplayRepresentations: [FaceChoice: DisplayRepresentation] = [.ticks: "Ticks", .numerals: "Numerals", .minimal: "Minimal"]
}

struct AnalogClockConfig: DeskIntent {
    static let title: LocalizedStringResource = "Analog Clock"
    @Parameter(title: "Theme", default: .appDefault) var theme: ThemeChoice
    @Parameter(title: "Dial", default: .ticks) var face: FaceChoice
    func apply(to o: inout WidgetOptions) { o.face = ClockFace(rawValue: face.rawValue) ?? .ticks }
}

// MARK: City

struct PlaceEntity: AppEntity {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "City"
    static let defaultQuery = PlaceQuery()
    var id: String       // the whole place, encoded, so no lookup is needed later
    var place: Place? { Data(base64Encoded: id).flatMap { try? JSONDecoder().decode(Place.self, from: $0) } }
    var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(title: "\(place?.name ?? "City")", subtitle: "\(place?.region ?? "")")
    }
    init(id: String) { self.id = id }
    init(_ p: Place) { id = ((try? JSONEncoder().encode(p)) ?? Data()).base64EncodedString() }
}

struct PlaceQuery: EntityStringQuery {
    func entities(for ids: [String]) async throws -> [PlaceEntity] { ids.map(PlaceEntity.init(id:)).filter { $0.place != nil } }
    func entities(matching string: String) async throws -> [PlaceEntity] { try await OpenMeteo.search(string).map(PlaceEntity.init) }
    func suggestedEntities() async throws -> [PlaceEntity] { Store.shared.load(.settings).place.map { [PlaceEntity($0)] } ?? [] }
}

struct WeatherConfig: DeskIntent {
    static let title: LocalizedStringResource = "Weather"
    static let description = IntentDescription("Leave the city empty to use the one set in the app.")
    @Parameter(title: "Theme", default: .appDefault) var theme: ThemeChoice
    @Parameter(title: "City") var city: PlaceEntity?
    func apply(to o: inout WidgetOptions) { o.place = city?.place }
}

// MARK: Focus

enum SlotChoice: String, AppEnum {
    case one, two, three
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Timer"
    static let caseDisplayRepresentations: [SlotChoice: DisplayRepresentation] = [.one: "Timer 1", .two: "Timer 2", .three: "Timer 3"]
    var number: Int { switch self { case .one: 1; case .two: 2; case .three: 3 } }
}

struct TimerConfig: DeskIntent {
    static let title: LocalizedStringResource = "Timer"
    @Parameter(title: "Theme", default: .appDefault) var theme: ThemeChoice
    @Parameter(title: "Timer", default: .one) var slot: SlotChoice
    @Parameter(title: "Minutes", default: 10, inclusiveRange: (1, 1440)) var minutes: Int
    func apply(to o: inout WidgetOptions) { o.slot = slot.number; o.minutes = minutes }
}

enum SpanChoice: String, AppEnum {
    case day, week, month, year
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Period"
    static let caseDisplayRepresentations: [SpanChoice: DisplayRepresentation] = [.day: "Day", .week: "Week", .month: "Month", .year: "Year"]
}

struct ProgressConfig: DeskIntent {
    static let title: LocalizedStringResource = "Time Progress"
    static let description = IntentDescription("The period applies to the small size.")
    @Parameter(title: "Theme", default: .appDefault) var theme: ThemeChoice
    @Parameter(title: "Period", default: .year) var span: SpanChoice
    func apply(to o: inout WidgetOptions) { o.span = ProgressSpan(rawValue: span.rawValue) ?? .year }
}

// MARK: Items made in the app

struct CountdownEntity: AppEntity {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Countdown"
    static let defaultQuery = CountdownQuery()
    var id: String; var name: String
    var displayRepresentation: DisplayRepresentation { DisplayRepresentation(title: "\(name)") }
    struct CountdownQuery: EntityQuery {
        private var all: [CountdownEntity] { Store.shared.load(.countdowns).map { .init(id: $0.id.uuidString, name: $0.title) } }
        func entities(for ids: [String]) async throws -> [CountdownEntity] { all.filter { ids.contains($0.id) } }
        func suggestedEntities() async throws -> [CountdownEntity] { all }
    }
}
struct CountdownConfig: DeskIntent {
    static let title: LocalizedStringResource = "Countdown"
    static let description = IntentDescription("Leave empty to always show the nearest one.")
    @Parameter(title: "Theme", default: .appDefault) var theme: ThemeChoice
    @Parameter(title: "Countdown") var item: CountdownEntity?
    func apply(to o: inout WidgetOptions) { o.itemID = item?.id }
}

struct NoteEntity: AppEntity {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Note"
    static let defaultQuery = NoteQuery()
    var id: String; var name: String
    var displayRepresentation: DisplayRepresentation { DisplayRepresentation(title: "\(name)") }
    struct NoteQuery: EntityQuery {
        private var all: [NoteEntity] {
            Store.shared.load(.notes).map { .init(id: $0.id.uuidString, name: $0.title.isEmpty ? String($0.body.prefix(30)) : $0.title) }
        }
        func entities(for ids: [String]) async throws -> [NoteEntity] { all.filter { ids.contains($0.id) } }
        func suggestedEntities() async throws -> [NoteEntity] { all }
    }
}
struct NoteConfig: DeskIntent {
    static let title: LocalizedStringResource = "Note"
    @Parameter(title: "Theme", default: .appDefault) var theme: ThemeChoice
    @Parameter(title: "Note") var item: NoteEntity?
    func apply(to o: inout WidgetOptions) { o.itemID = item?.id }
}

struct CounterEntity: AppEntity {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Counter"
    static let defaultQuery = CounterQuery()
    var id: String; var name: String
    var displayRepresentation: DisplayRepresentation { DisplayRepresentation(title: "\(name)") }
    struct CounterQuery: EntityQuery {
        private var all: [CounterEntity] { Store.shared.load(.counters).map { .init(id: $0.id.uuidString, name: $0.name) } }
        func entities(for ids: [String]) async throws -> [CounterEntity] { all.filter { ids.contains($0.id) } }
        func suggestedEntities() async throws -> [CounterEntity] { all }
    }
}
struct CounterConfig: DeskIntent {
    static let title: LocalizedStringResource = "Counter"
    @Parameter(title: "Theme", default: .appDefault) var theme: ThemeChoice
    @Parameter(title: "Counter") var item: CounterEntity?
    func apply(to o: inout WidgetOptions) { o.itemID = item?.id }
}

struct PhotoEntity: AppEntity {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Photo"
    static let defaultQuery = PhotoQuery()
    var id: String; var name: String
    var displayRepresentation: DisplayRepresentation { DisplayRepresentation(title: "\(name)") }
    struct PhotoQuery: EntityQuery {
        private var all: [PhotoEntity] {
            Store.shared.load(.photos).enumerated().map { .init(id: $1.id.uuidString, name: $1.caption.isEmpty ? "Photo \($0 + 1)" : $1.caption) }
        }
        func entities(for ids: [String]) async throws -> [PhotoEntity] { all.filter { ids.contains($0.id) } }
        func suggestedEntities() async throws -> [PhotoEntity] { all }
    }
}
struct PhotoConfig: DeskIntent {
    static let title: LocalizedStringResource = "Photo"
    static let description = IntentDescription("Leave empty for a different photo each day.")
    @Parameter(title: "Theme", default: .appDefault) var theme: ThemeChoice
    @Parameter(title: "Photo") var item: PhotoEntity?
    func apply(to o: inout WidgetOptions) { o.itemID = item?.id }
}

struct LauncherEntity: AppEntity {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "App"
    static let defaultQuery = LauncherQuery()
    var id: String; var name: String
    var displayRepresentation: DisplayRepresentation { DisplayRepresentation(title: "\(name)") }
    struct LauncherQuery: EntityQuery {
        private var all: [LauncherEntity] { Store.shared.load(.launcher).map { .init(id: $0.id, name: $0.name) } }
        func entities(for ids: [String]) async throws -> [LauncherEntity] { all.filter { ids.contains($0.id) } }
        func suggestedEntities() async throws -> [LauncherEntity] { all }
    }
}
struct LauncherConfig: DeskIntent {
    static let title: LocalizedStringResource = "Launcher"
    static let description = IntentDescription("The app applies to the small size.")
    @Parameter(title: "Theme", default: .appDefault) var theme: ThemeChoice
    @Parameter(title: "App") var item: LauncherEntity?
    func apply(to o: inout WidgetOptions) { o.itemID = item?.id }
}

enum CurrencyChoice: String, AppEnum {
    case app, EUR, USD, GBP, CHF, JPY, AUD, CAD, SEK, NOK, PLN
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Currency"
    static let caseDisplayRepresentations: [CurrencyChoice: DisplayRepresentation] = [
        .app: "Same as app", .EUR: "EUR", .USD: "USD", .GBP: "GBP", .CHF: "CHF", .JPY: "JPY", .AUD: "AUD",
        .CAD: "CAD", .SEK: "SEK", .NOK: "NOK", .PLN: "PLN",
    ]
}
struct RatesConfig: DeskIntent {
    static let title: LocalizedStringResource = "Exchange Rates"
    @Parameter(title: "Theme", default: .appDefault) var theme: ThemeChoice
    @Parameter(title: "Base currency", default: .app) var base: CurrencyChoice
    func apply(to o: inout WidgetOptions) { o.base = base == .app ? nil : base.rawValue }
}
