import Foundation

/// Sunrise equation (NOAA low-precision form); good to about a minute at mid-latitudes.
enum Sun {
    enum Day: Equatable {
        case normal(rise: Date, fall: Date)
        case alwaysUp, alwaysDown
    }

    private static func rad(_ d: Double) -> Double { d * .pi / 180 }
    private static func deg(_ r: Double) -> Double { r * 180 / .pi }

    private static func position(_ t: Double) -> (declination: Double, equationOfTime: Double) {
        let l0 = (280.46646 + t * (36000.76983 + t * 0.0003032)).truncatingRemainder(dividingBy: 360)
        let m = 357.52911 + t * (35999.05029 - 0.0001537 * t)
        let e = 0.016708634 - t * (0.000042037 + 0.0000001267 * t)
        let c = sin(rad(m)) * (1.914602 - t * (0.004817 + 0.000014 * t))
            + sin(rad(2 * m)) * (0.019993 - 0.000101 * t) + sin(rad(3 * m)) * 0.000289
        let omega = 125.04 - 1934.136 * t
        let lambda = l0 + c - 0.00569 - 0.00478 * sin(rad(omega))
        let eps0 = 23 + (26 + (21.448 - t * (46.815 + t * (0.00059 - t * 0.001813))) / 60) / 60
        let eps = eps0 + 0.00256 * cos(rad(omega))
        let decl = deg(asin(sin(rad(eps)) * sin(rad(lambda))))
        let y = pow(tan(rad(eps / 2)), 2)
        let eot = 4 * deg(y * sin(2 * rad(l0)) - 2 * e * sin(rad(m)) + 4 * e * y * sin(rad(m)) * cos(2 * rad(l0))
            - 0.5 * y * y * sin(4 * rad(l0)) - 1.25 * e * e * sin(2 * rad(m)))
        return (decl, eot)
    }

    private static func century(_ d: Date) -> Double { (d.timeIntervalSince1970 / 86400 + 2440587.5 - 2451545) / 36525 }

    /// Rise and set for the local calendar day containing `date`.
    static func day(_ date: Date, latitude: Double, longitude: Double, zone: TimeZone) -> Day {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = zone
        let noon = cal.date(bySettingHour: 12, minute: 0, second: 0, of: date) ?? date
        var utc = Calendar(identifier: .gregorian)
        utc.timeZone = TimeZone(secondsFromGMT: 0)!
        // UTC midnight of the *local* calendar date.
        let c = cal.dateComponents([.year, .month, .day], from: noon)
        let midnight = utc.date(from: c)!

        // Mean solar noon, on the day it falls in local time. Zones such as UTC+14
        // at 157° W are a whole day away from what the longitude alone suggests.
        let mean = 720 - 4 * longitude
        let transit = mean + 1440 * ((noon.timeIntervalSince(midnight) / 60 - mean) / 1440).rounded()

        func event(rising: Bool) -> Double? { // minutes after UTC midnight
            var minutes = transit
            for _ in 0..<3 {
                let p = position(century(midnight.addingTimeInterval(minutes * 60)))
                let cosH = cos(rad(90.833)) / (cos(rad(latitude)) * cos(rad(p.declination)))
                    - tan(rad(latitude)) * tan(rad(p.declination))
                guard abs(cosH) <= 1 else { return nil }
                let h = deg(acos(cosH))
                minutes = transit - 4 * (rising ? h : -h) - p.equationOfTime
            }
            return minutes
        }
        if let r = event(rising: true), let s = event(rising: false) {
            return .normal(rise: midnight.addingTimeInterval(r * 60), fall: midnight.addingTimeInterval(s * 60))
        }
        let decl = position(century(noon)).declination
        return latitude * decl > 0 ? .alwaysUp : .alwaysDown
    }
}

/// Moon phase from the Sun–Moon elongation (Meeus ch. 47/48, main terms).
enum Moon {
    static let synodicMonth = 29.530588853

    /// Elongation in degrees: 0 new, 90 first quarter, 180 full, 270 last quarter.
    static func elongation(_ date: Date) -> Double {
        let t = (date.timeIntervalSince1970 / 86400 + 2440587.5 - 2451545) / 36525
        func r(_ d: Double) -> Double { d.truncatingRemainder(dividingBy: 360) * .pi / 180 }
        let d = r(297.8501921 + 445267.1114034 * t)
        let m = r(357.5291092 + 35999.0502909 * t)
        let mp = r(134.9633964 + 477198.8675055 * t)
        let f = r(93.2720950 + 483202.0175233 * t)
        let moonLongitude = 218.3164477 + 481267.88123421 * t
            + 6.289 * sin(mp) + 1.274 * sin(2 * d - mp) + 0.658 * sin(2 * d) + 0.214 * sin(2 * mp)
            - 0.186 * sin(m) - 0.114 * sin(2 * f) + 0.059 * sin(2 * d - 2 * mp) + 0.057 * sin(2 * d - m - mp)
        let sunLongitude = 280.46646 + 36000.76983 * t + 1.915 * sin(m) + 0.020 * sin(2 * m)
        let e = (moonLongitude - sunLongitude).truncatingRemainder(dividingBy: 360)
        return e < 0 ? e + 360 : e
    }

    static func illumination(_ date: Date) -> Double { (1 - cos(elongation(date) * .pi / 180)) / 2 }

    static func name(_ date: Date) -> String {
        switch elongation(date) {
        case ..<6, 354...: "New moon"
        case ..<84: "Waxing crescent"
        case ..<96: "First quarter"
        case ..<174: "Waxing gibbous"
        case ..<186: "Full moon"
        case ..<264: "Waning gibbous"
        case ..<276: "Last quarter"
        default: "Waning crescent"
        }
    }

    /// Next instant the elongation reaches `target` degrees.
    static func next(_ target: Double, after date: Date) -> Date {
        func gap(_ d: Date) -> Double {
            let g = (target - elongation(d)).truncatingRemainder(dividingBy: 360)
            return g < 0 ? g + 360 : g
        }
        var guess = date.addingTimeInterval(gap(date) / 360 * synodicMonth * 86400)
        for _ in 0..<6 {
            var g = gap(guess)
            if g > 180 { g -= 360 }
            guess = guess.addingTimeInterval(g / 360 * synodicMonth * 86400)
        }
        return guess
    }
}

/// Word-clock phrase and the letters it lights up.
enum WordClock {
    static let grid = ["ITLISASAMPM", "ACQUARTERDC", "TWENTYFIVEX", "HALFSTENFTO", "PASTERUNINE",
                       "ONESIXTHREE", "FOURFIVETWO", "EIGHTELEVEN", "SEVENTWELVE", "TENSEOCLOCK"]
    private typealias Span = (row: Int, col: Int, len: Int)
    private static let hours: [Span] = [(8, 5, 6), (5, 0, 3), (6, 8, 3), (5, 6, 5), (6, 0, 4), (6, 4, 4),
                                        (5, 3, 3), (8, 0, 5), (7, 0, 5), (4, 7, 4), (9, 0, 3), (7, 5, 6)]

    /// Rounded down to five minutes, as physical word clocks do.
    private static func spans(hour: Int, minute: Int) -> [Span] {
        let five = minute / 5
        let past: Span = (4, 0, 4), to: Span = (3, 9, 2)
        let a: Span = (1, 0, 1), quarter: Span = (1, 2, 7), twenty: Span = (2, 0, 6), fiveW: Span = (2, 6, 4)
        let half: Span = (3, 0, 4), ten: Span = (3, 5, 3)
        let steps: [Int: [Span]] = [0: [], 1: [fiveW], 2: [ten], 3: [a, quarter], 4: [twenty], 5: [twenty, fiveW], 6: [half]]
        var out: [Span] = [(0, 0, 2), (0, 3, 2)]
        out += steps[five <= 6 ? five : 12 - five]!
        if five > 0 { out.append(five <= 6 ? past : to) }
        out.append(hours[(five <= 6 ? hour : hour + 1) % 12])
        if five == 0 { out.append((9, 5, 6)) }
        return out
    }

    static func lit(hour: Int, minute: Int) -> Set<Int> {
        Set(spans(hour: hour, minute: minute).flatMap { s in (0..<s.len).map { s.row * 11 + s.col + $0 } })
    }

    static func phrase(hour: Int, minute: Int) -> String {
        spans(hour: hour, minute: minute).map { s in
            String(Array(grid[s.row])[s.col..<(s.col + s.len)])
        }.joined(separator: " ")
    }
}

/// Month layout in weeks, honouring the user's first weekday.
struct MonthGrid {
    let days: [Date]          // whole weeks, including neighbours
    let month: Int
    let weekdaySymbols: [String]
    let calendar: Calendar

    init(containing date: Date, calendar: Calendar = .current) {
        self.calendar = calendar
        let first = calendar.dateInterval(of: .month, for: date)!.start
        let count = calendar.range(of: .day, in: .month, for: date)!.count
        let lead = (calendar.component(.weekday, from: first) - calendar.firstWeekday + 7) % 7
        let total = (lead + count + 6) / 7 * 7
        days = (0..<total).map { calendar.date(byAdding: .day, value: $0 - lead, to: first)! }
        month = calendar.component(.month, from: date)
        let s = calendar.veryShortStandaloneWeekdaySymbols
        weekdaySymbols = (0..<7).map { s[(calendar.firstWeekday - 1 + $0) % 7] }
    }

    var weeks: [[Date]] { stride(from: 0, to: days.count, by: 7).map { Array(days[$0..<$0 + 7]) } }
    func inMonth(_ d: Date) -> Bool { calendar.component(.month, from: d) == month }
}

enum ProgressSpan: String, Codable, CaseIterable {
    case day, week, month, year

    var component: Calendar.Component {
        switch self { case .day: .day; case .week: .weekOfYear; case .month: .month; case .year: .year }
    }

    func fraction(at date: Date, calendar: Calendar = .current) -> Double {
        guard let i = calendar.dateInterval(of: component, for: date) else { return 0 }
        return date.timeIntervalSince(i.start) / i.duration
    }
}
