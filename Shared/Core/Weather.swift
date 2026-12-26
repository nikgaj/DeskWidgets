import Foundation

struct WeatherReport: Codable {
    struct Current: Codable {
        var time: Double
        var temperature_2m: Double
        var relative_humidity_2m: Double?
        var apparent_temperature: Double?
        var is_day: Int
        var precipitation: Double?
        var weather_code: Int
        var pressure_msl: Double?
        var wind_speed_10m: Double?
        var wind_direction_10m: Double?
        var wind_gusts_10m: Double?
    }
    struct Hourly: Codable {
        var time: [Double]
        var temperature_2m: [Double?]
        var weather_code: [Int?]
        var precipitation_probability: [Double?]
        var is_day: [Int?]
        var uv_index: [Double?]
    }
    struct Daily: Codable {
        var time: [Double]
        var weather_code: [Int?]
        var temperature_2m_max: [Double?]
        var temperature_2m_min: [Double?]
        var sunrise: [Double?]
        var sunset: [Double?]
        var uv_index_max: [Double?]
        var precipitation_probability_max: [Double?]
    }
    var current: Current
    var hourly: Hourly
    var daily: Daily
    var timezone: String

    struct Hour: Identifiable { var date: Date; var temp: Double; var code: Int; var rain: Double; var day: Bool; var uv: Double
        var id: Date { date } }
    struct Day: Identifiable { var date: Date; var code: Int; var high: Double; var low: Double; var rain: Double; var uv: Double
        var id: Date { date } }

    var hours: [Hour] {
        hourly.time.indices.compactMap { i in
            guard let t = hourly.temperature_2m[safe: i] ?? nil, let c = hourly.weather_code[safe: i] ?? nil else { return nil }
            return Hour(date: Date(timeIntervalSince1970: hourly.time[i]), temp: t, code: c,
                        rain: (hourly.precipitation_probability[safe: i] ?? nil) ?? 0,
                        day: ((hourly.is_day[safe: i] ?? nil) ?? 1) == 1,
                        uv: (hourly.uv_index[safe: i] ?? nil) ?? 0)
        }
    }

    var days: [Day] {
        daily.time.indices.compactMap { i in
            guard let h = daily.temperature_2m_max[safe: i] ?? nil, let l = daily.temperature_2m_min[safe: i] ?? nil,
                  let c = daily.weather_code[safe: i] ?? nil else { return nil }
            return Day(date: Date(timeIntervalSince1970: daily.time[i]), code: c, high: h, low: l,
                       rain: (daily.precipitation_probability_max[safe: i] ?? nil) ?? 0,
                       uv: (daily.uv_index_max[safe: i] ?? nil) ?? 0)
        }
    }

    /// Hours from the one containing `date` on.
    func upcomingHours(from date: Date, count: Int) -> [Hour] {
        Array(hours.drop { $0.date.addingTimeInterval(3600) <= date }.prefix(count))
    }

    func upcomingDays(from date: Date, count: Int) -> [Day] {
        Array(days.drop { $0.date.addingTimeInterval(86400) <= date }.prefix(count))
    }

    /// Observed conditions while fresh; after that, the forecast for the hour.
    func now(at date: Date) -> (temp: Double, code: Int, day: Bool, isForecast: Bool) {
        let age = date.timeIntervalSince1970 - current.time
        if age < 5400 || upcomingHours(from: date, count: 1).isEmpty {
            return (current.temperature_2m, current.weather_code, current.is_day == 1, false)
        }
        let h = upcomingHours(from: date, count: 1)[0]
        return (h.temp, h.code, h.day, true)
    }
}

struct AirReport: Codable {
    struct Current: Codable {
        var time: Double
        var european_aqi: Double?
        var us_aqi: Double?
        var pm2_5: Double?
        var pm10: Double?
        var ozone: Double?
        var nitrogen_dioxide: Double?
    }
    var current: Current

    /// US EPA AQI bands.
    static func band(_ aqi: Double) -> (name: String, level: Int) {
        switch aqi {
        case ...50: ("Good", 0)
        case ...100: ("Moderate", 1)
        case ...150: ("Sensitive groups", 2)
        case ...200: ("Unhealthy", 3)
        case ...300: ("Very unhealthy", 4)
        default: ("Hazardous", 5)
        }
    }
}

extension Array {
    subscript(safe i: Int) -> Element? { indices.contains(i) ? self[i] : nil }
}

/// WMO weather interpretation codes, as documented by Open-Meteo.
enum WMO {
    static func text(_ code: Int) -> String {
        switch code {
        case 0: "Clear"
        case 1: "Mostly clear"
        case 2: "Partly cloudy"
        case 3: "Overcast"
        case 45, 48: "Fog"
        case 51, 53, 55: "Drizzle"
        case 56, 57: "Freezing drizzle"
        case 61: "Light rain"
        case 63: "Rain"
        case 65: "Heavy rain"
        case 66, 67: "Freezing rain"
        case 71: "Light snow"
        case 73: "Snow"
        case 75: "Heavy snow"
        case 77: "Snow grains"
        case 80, 81: "Showers"
        case 82: "Violent showers"
        case 85, 86: "Snow showers"
        case 95: "Thunderstorm"
        case 96, 99: "Hail storm"
        default: "Unknown"
        }
    }

    static func symbol(_ code: Int, day: Bool) -> String {
        switch code {
        case 0, 1: day ? "sun.max.fill" : "moon.stars.fill"
        case 2: day ? "cloud.sun.fill" : "cloud.moon.fill"
        case 3: "cloud.fill"
        case 45, 48: "cloud.fog.fill"
        case 51, 53, 55: "cloud.drizzle.fill"
        case 56, 57, 66, 67: "cloud.sleet.fill"
        case 61, 63: "cloud.rain.fill"
        case 65, 82: "cloud.heavyrain.fill"
        case 71, 73, 75, 77, 85, 86: "cloud.snow.fill"
        case 80, 81: day ? "cloud.sun.rain.fill" : "cloud.moon.rain.fill"
        case 95, 96, 99: "cloud.bolt.rain.fill"
        default: "questionmark.circle"
        }
    }
}

// MARK: Networking with an on-disk cache

struct Cached<T: Codable>: Codable { var fetchedAt: Date; var value: T }

enum NetworkError: Error { case status(Int) }

struct RemoteCache {
    var store: Store = .shared
    var fetch: (URL) async throws -> Data = { url in
        var request = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 12)
        request.setValue("DeskWidgets/1.0", forHTTPHeaderField: "User-Agent")
        let (data, response) = try await URLSession.shared.data(for: request)
        if let code = (response as? HTTPURLResponse)?.statusCode, code != 200 { throw NetworkError.status(code) }
        return data
    }

    /// Fresh cache → network → old cache marked stale (up to `maxAge`) → failure.
    func get<T: Codable>(_ url: URL, key: String, ttl: TimeInterval, maxAge: TimeInterval,
                         now: Date = Date(), cacheOnly: Bool = false) async -> Feed<T> {
        let slot = Store.Key<Cached<T>?>(name: "net-" + key, fallback: nil)
        let cached = store.load(slot)
        if let c = cached, now.timeIntervalSince(c.fetchedAt) < ttl, c.fetchedAt <= now { return .ready(c.value, asOf: nil) }
        if !cacheOnly {
            do {
                let value = try JSONDecoder().decode(T.self, from: try await fetch(url))
                store.save(slot, Cached(fetchedAt: now, value: value))
                return .ready(value, asOf: nil)
            } catch {
                if cached == nil { return .failed(Self.describe(error)) }
            }
        }
        if let c = cached, now.timeIntervalSince(c.fetchedAt) < maxAge { return .ready(c.value, asOf: c.fetchedAt) }
        return .failed("Data is too old to show")
    }

    static func describe(_ error: Error) -> String {
        switch error {
        case let e as URLError where [.notConnectedToInternet, .networkConnectionLost, .dataNotAllowed].contains(e.code): "You're offline"
        case let e as URLError where e.code == .timedOut: "The server took too long"
        case NetworkError.status(429): "Rate limit reached"
        case NetworkError.status(let s): "Server error \(s)"
        case is DecodingError: "Unexpected server reply"
        default: "Can't reach the server"
        }
    }
}

enum OpenMeteo {
    private static func url(_ base: String, _ q: [String: String]) -> URL {
        var c = URLComponents(string: base)!
        c.queryItems = q.sorted { $0.key < $1.key }.map { .init(name: $0.key, value: $0.value) }
        return c.url!
    }

    private static func coords(_ p: Place) -> [String: String] {
        ["latitude": String(format: "%.3f", p.latitude), "longitude": String(format: "%.3f", p.longitude),
         "timezone": "auto", "timeformat": "unixtime"]
    }

    private static func slug(_ p: Place) -> String { String(format: "%.2f_%.2f", p.latitude, p.longitude) }

    static func weather(_ p: Place, cache: RemoteCache = .init(), cacheOnly: Bool = false) async -> Feed<WeatherReport> {
        let u = url("https://api.open-meteo.com/v1/forecast", coords(p).merging([
            "current": "temperature_2m,relative_humidity_2m,apparent_temperature,is_day,precipitation,weather_code,pressure_msl,wind_speed_10m,wind_direction_10m,wind_gusts_10m",
            "hourly": "temperature_2m,weather_code,precipitation_probability,is_day,uv_index",
            "daily": "weather_code,temperature_2m_max,temperature_2m_min,sunrise,sunset,uv_index_max,precipitation_probability_max",
            "forecast_days": "10",
        ]) { a, _ in a })
        return await cache.get(u, key: "weather-" + slug(p), ttl: 15 * 60, maxAge: 36 * 3600, cacheOnly: cacheOnly)
    }

    static func air(_ p: Place, cache: RemoteCache = .init(), cacheOnly: Bool = false) async -> Feed<AirReport> {
        let u = url("https://air-quality-api.open-meteo.com/v1/air-quality", coords(p).merging([
            "current": "us_aqi,european_aqi,pm2_5,pm10,ozone,nitrogen_dioxide",
        ]) { a, _ in a })
        return await cache.get(u, key: "air-" + slug(p), ttl: 45 * 60, maxAge: 12 * 3600, cacheOnly: cacheOnly)
    }

    static func search(_ text: String) async throws -> [Place] {
        struct Reply: Decodable {
            struct R: Decodable { var name: String; var latitude: Double; var longitude: Double
                var timezone: String?; var country: String?; var admin1: String? }
            var results: [R]?
        }
        let q = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard q.count >= 2 else { return [] }
        let u = url("https://geocoding-api.open-meteo.com/v1/search", ["name": q, "count": "10", "language": "en"])
        let data = try await RemoteCache().fetch(u)
        return (try JSONDecoder().decode(Reply.self, from: data).results ?? []).map {
            Place(name: $0.name, region: [$0.admin1, $0.country].compactMap { $0 }.joined(separator: ", "),
                  latitude: $0.latitude, longitude: $0.longitude, timeZone: $0.timezone ?? TimeZone.current.identifier)
        }
    }
}

/// European Central Bank reference rates through frankfurter.dev (keyless).
struct RatesReport: Codable {
    var base: String
    var rates: [String: [String: Double]]   // date → currency → rate

    static let supported = ["EUR", "USD", "GBP", "CHF", "JPY", "AUD", "CAD", "CNY", "CZK", "DKK", "HUF", "INR",
                            "KRW", "MXN", "NOK", "NZD", "PLN", "RON", "SEK", "SGD", "TRY", "ZAR"]

    var dates: [String] { rates.keys.sorted() }
    func series(_ code: String) -> [Double] { dates.compactMap { rates[$0]?[code] } }

    static func load(base: String, targets: [String], cache: RemoteCache = .init(), cacheOnly: Bool = false,
                     now: Date = Date()) async -> Feed<RatesReport> {
        let list = targets.filter { $0 != base && supported.contains($0) }.sorted()
        guard supported.contains(base), !list.isEmpty else { return .needsSetup }
        let from = DayKey.make(now.addingTimeInterval(-30 * 86400))
        let u = URL(string: "https://api.frankfurter.dev/v1/\(from)..?base=\(base)&symbols=\(list.joined(separator: ","))")!
        return await cache.get(u, key: "rates-\(base)-\(list.joined())", ttl: 4 * 3600, maxAge: 7 * 86400, now: now, cacheOnly: cacheOnly)
    }
}
