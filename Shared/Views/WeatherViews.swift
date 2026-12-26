import SwiftUI

struct WeatherIcon: View {
    @Environment(\.theme) var t
    var code: Int
    var day: Bool
    var size: CGFloat
    var body: some View {
        // Single-ink themes keep their look; the others get two-tone symbols.
        Image(systemName: WMO.symbol(code, day: day))
            .symbolRenderingMode(t.isMono ? .monochrome : .palette)
            .font(.system(size: size))
            .foregroundStyle(code <= 1 ? t.accent.color : t.ink.color, t.accent.color)
            .accessibilityLabel(WMO.text(code))
    }
}

struct WeatherNowView: View {
    @Environment(\.theme) var t
    @Environment(\.fmt) var fmt
    var c: Ctx
    var body: some View {
        FeedView(feed: c.data.weather, what: "weather") { w in
            let now = w.now(at: c.date)
            let today = w.upcomingDays(from: c.date, count: 1).first
            if c.size == .small {
                VStack(alignment: .leading, spacing: 0) {
                    HStack(alignment: .top) {
                        Text(c.data.place?.name ?? "").styled(t, 14, .semibold).lineLimit(1).minimumScaleFactor(0.65)
                        Spacer(minLength: 2)
                        WeatherIcon(code: now.code, day: now.day, size: 20)
                    }
                    Spacer(minLength: 0)
                    Text(fmt.temp(now.temp)).font(t.number(56)).lineLimit(1).minimumScaleFactor(0.6)
                    Spacer(minLength: 0)
                    Text(WMO.text(now.code)).styled(t, 13, .semibold).lineLimit(1)
                    if let s = c.data.weather.staleDate { StaleTag(date: s) } else if let d = today {
                        Text("H \(fmt.temp(d.high))  L \(fmt.temp(d.low))").styled(t, 12, .medium, t.ink2)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            } else {
                HStack(spacing: 18) {
                    VStack(alignment: .leading, spacing: 0) {
                        Text(c.data.place?.name ?? "").styled(t, 15, .semibold).lineLimit(1)
                        Spacer(minLength: 0)
                        Text(fmt.temp(now.temp)).font(t.number(62)).lineLimit(1).minimumScaleFactor(0.6)
                        Spacer(minLength: 0)
                        Text(WMO.text(now.code)).styled(t, 13, .semibold).lineLimit(1)
                        if let d = today { Text("H \(fmt.temp(d.high))  L \(fmt.temp(d.low))").styled(t, 12, .medium, t.ink2) }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    VStack(alignment: .trailing, spacing: 8) {
                        WeatherIcon(code: now.code, day: now.day, size: 38).frame(height: 44)
                        Spacer(minLength: 0)
                        HStack(spacing: 0) {
                            ForEach(w.upcomingHours(from: c.date.addingTimeInterval(3600), count: 4)) { h in
                                VStack(spacing: 5) {
                                    Text(fmt.hour(h.date)).styled(t, 10.5, .medium, t.ink2)
                                    WeatherIcon(code: h.code, day: h.day, size: 13).frame(height: 16)
                                    Text(fmt.temp(h.temp)).styled(t, 12, .semibold)
                                }
                                .lineLimit(1).minimumScaleFactor(0.7).frame(maxWidth: .infinity)
                            }
                        }
                        StaleTag(date: c.data.weather.staleDate)
                    }
                    .frame(width: 168)
                }
            }
        }
    }
}

struct HourlyView: View {
    @Environment(\.theme) var t
    @Environment(\.fmt) var fmt
    var c: Ctx
    var body: some View {
        FeedView(feed: c.data.weather, what: "forecast") { w in
            let hours = w.upcomingHours(from: c.date, count: 8)
            let temps = hours.map(\.temp)
            VStack(spacing: 6) {
                Header(title: c.data.place?.name ?? "", symbol: "clock", trailing: c.data.weather.staleDate == nil ? "Next \(hours.count) hours" : nil)
                HStack(spacing: 0) {
                    ForEach(hours) { h in
                        VStack(spacing: 4) {
                            Text(h.id == hours.first?.id ? "Now" : fmt.hour(h.date)).styled(t, 10.5, .medium, t.ink2)
                            WeatherIcon(code: h.code, day: h.day, size: 14).frame(height: 17)
                            Text(fmt.temp(h.temp)).styled(t, 13, .semibold)
                        }
                        .lineLimit(1).minimumScaleFactor(0.7).frame(maxWidth: .infinity)
                    }
                }
                GeometryReader { g in
                    let inset = g.size.width / CGFloat(max(1, hours.count)) / 2
                    ZStack {
                        Sparkline(values: temps).stroke(t.accent.color, style: StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))
                            .widgetAccentable()
                            .padding(.horizontal, inset).padding(.vertical, 3)
                    }
                }
                HStack(spacing: 0) {
                    ForEach(hours) { h in
                        Text(h.rain >= 10 ? "\(Int(h.rain))%" : " ").styled(t, 10.5, .semibold, t.accent).frame(maxWidth: .infinity)
                    }
                }
                .lineLimit(1)
                StaleTag(date: c.data.weather.staleDate)
            }
        }
    }
}

struct DailyView: View {
    @Environment(\.theme) var t
    @Environment(\.fmt) var fmt
    var c: Ctx
    var body: some View {
        FeedView(feed: c.data.weather, what: "forecast") { w in
            if c.size == .medium {
                let days = w.upcomingDays(from: c.date, count: 6)
                VStack(spacing: 8) {
                    Header(title: c.data.place?.name ?? "", symbol: "calendar")
                    HStack(spacing: 0) {
                        ForEach(days) { d in
                            VStack(spacing: 6) {
                                Text(d.id == days.first?.id ? "Today" : zoned.shortWeekday(d.date)).styled(t, 11, .semibold, t.ink2)
                                WeatherIcon(code: d.code, day: true, size: 19).frame(height: 24)
                                Text(fmt.temp(d.high)).styled(t, 15, .semibold)
                                Text(fmt.temp(d.low)).styled(t, 13, .regular, t.ink2)
                            }
                            .lineLimit(1).minimumScaleFactor(0.6).frame(maxWidth: .infinity)
                        }
                    }
                    .frame(maxHeight: .infinity)
                    StaleTag(date: c.data.weather.staleDate)
                }
            } else {
                let days = w.upcomingDays(from: c.date, count: 8)
                let lo = days.map(\.low).min() ?? 0, hi = days.map(\.high).max() ?? 1
                let span = max(1, hi - lo)
                VStack(alignment: .leading, spacing: 0) {
                    HStack(alignment: .firstTextBaseline) {
                        Text(c.data.place?.name ?? "").styled(t, 20, .semibold).lineLimit(1)
                        Spacer()
                        Text(fmt.temp(w.now(at: c.date).temp)).font(t.number(26))
                    }
                    ForEach(days) { d in
                        Spacer(minLength: 0)
                        HStack(spacing: 8) {
                            Text(d.id == days.first?.id ? "Today" : zoned.shortWeekday(d.date)).styled(t, 13, .semibold).frame(width: 48, alignment: .leading)
                            WeatherIcon(code: d.code, day: true, size: 15).frame(width: 24)
                            Text(d.rain >= 10 ? "\(Int(d.rain))%" : "").styled(t, 11, .semibold, t.accent).frame(width: 34, alignment: .leading)
                            Text(fmt.temp(d.low)).styled(t, 13, .regular, t.ink2).frame(width: 32, alignment: .trailing)
                            GeometryReader { g in
                                Capsule().fill(t.track)
                                Capsule().fill(LinearGradient(colors: [t.accent2.color, t.accent.color], startPoint: .leading, endPoint: .trailing))
                                    .frame(width: max(6, g.size.width * (d.high - d.low) / span))
                                    .offset(x: g.size.width * (d.low - lo) / span)
                                    .widgetAccentable()
                            }
                            .frame(height: 5)
                            Text(fmt.temp(d.high)).styled(t, 13, .semibold).frame(width: 32, alignment: .trailing)
                        }
                        .lineLimit(1).minimumScaleFactor(0.7)
                    }
                    Spacer(minLength: 0)
                    StaleTag(date: c.data.weather.staleDate)
                }
            }
        }
    }
    private var zoned: Fmt { Fmt(settings: c.data.settings, zone: c.data.place?.zone ?? .current) }
}

struct ConditionsView: View {
    @Environment(\.theme) var t
    @Environment(\.fmt) var fmt
    var c: Ctx

    static let compass = ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]
    static func compassPoint(_ deg: Double) -> String { compass[Int((deg / 45).rounded()) % 8] }

    private func tiles(_ w: WeatherReport) -> [(String, String, String, String)] {
        let n = w.current, hour = w.upcomingHours(from: c.date, count: 1).first
        let wind = n.wind_speed_10m.map(fmt.wind)
        let uv = hour?.uv ?? 0
        return [
            ("thermometer.medium", "Feels like", n.apparent_temperature.map(fmt.temp) ?? "–", ""),
            ("humidity.fill", "Humidity", n.relative_humidity_2m.map { "\(Int($0))" } ?? "–", "%"),
            ("wind", "Wind " + (n.wind_direction_10m.map(Self.compassPoint) ?? ""), wind?.value ?? "–", wind?.unit ?? ""),
            ("sun.max.fill", "UV index", "\(Int(uv.rounded()))", uv < 3 ? "low" : uv < 6 ? "moderate" : uv < 8 ? "high" : "very high"),
            ("gauge.with.dots.needle.33percent", "Pressure", n.pressure_msl.map { "\(Int($0.rounded()))" } ?? "–", "hPa"),
            ("umbrella.fill", "Rain chance", hour.map { "\(Int($0.rain))" } ?? "–", "%"),
        ]
    }

    var body: some View {
        FeedView(feed: c.data.weather, what: "conditions") { w in
            let items = tiles(w), cols = c.size == .medium ? 3 : 2
            VStack(alignment: .leading, spacing: 9) {
                Header(title: c.data.place?.name ?? "", trailing: WMO.text(w.now(at: c.date).code))
                Grid(horizontalSpacing: 7, verticalSpacing: 7) {
                    ForEach(0..<(6 / cols), id: \.self) { row in
                        GridRow {
                            ForEach(0..<cols, id: \.self) { col in
                                let i = items[row * cols + col]
                                VStack(alignment: .leading, spacing: 1) {
                                    HStack(spacing: 4) {
                                        Image(systemName: i.0).font(.system(size: 10, weight: .semibold)).foregroundStyle(t.accent.color)
                                        Text(i.1).styled(t, c.size == .medium ? 10 : 12, .medium, t.ink2)
                                    }
                                    if c.size == .large { Spacer(minLength: 0) }
                                    HStack(alignment: .firstTextBaseline, spacing: 3) {
                                        Text(i.2).font(t.number(c.size == .medium ? 19 : 34))
                                        Text(i.3).styled(t, c.size == .medium ? 10 : 13, .medium, t.ink2)
                                    }
                                }
                                .lineLimit(1).minimumScaleFactor(0.6)
                                .padding(.horizontal, 9).padding(.vertical, c.size == .medium ? 5 : 10)
                                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
                                .background(t.tile, in: RoundedRectangle(cornerRadius: t.corner))
                            }
                        }
                    }
                }
                StaleTag(date: c.data.weather.staleDate)
            }
        }
    }
}

struct AirView: View {
    @Environment(\.theme) var t
    var c: Ctx
    var body: some View {
        FeedView(feed: c.data.air, what: "air data") { a in
            if let aqi = a.current.us_aqi {
                let band = AirReport.band(aqi)
                HStack(spacing: 20) {
                    VStack(alignment: .leading, spacing: 0) {
                        Header(title: c.size == .small ? "Air quality" : c.data.place?.name ?? "", symbol: "aqi.medium")
                        Spacer(minLength: 0)
                        Text("\(Int(aqi))").font(t.number(50)).lineLimit(1)
                        Text(band.name).styled(t, 14, .semibold, t.quality(band.level)).lineLimit(1).minimumScaleFactor(0.7).widgetAccentable()
                        Spacer(minLength: 0)
                        GeometryReader { g in
                            Capsule().fill(t.track)
                            Circle().fill(t.quality(band.level).color).frame(width: 10, height: 10)
                                .offset(x: (g.size.width - 10) * min(1, aqi / 300), y: -2)
                        }
                        .frame(height: 6)
                        if c.data.air.staleDate != nil { StaleTag(date: c.data.air.staleDate).padding(.top, 5) }
                    }
                    .frame(width: c.size == .small ? nil : 130)
                    if c.size != .small {
                        VStack(spacing: 9) {
                            row("PM2.5", a.current.pm2_5, 35); row("PM10", a.current.pm10, 150)
                            row("Ozone", a.current.ozone, 140); row("NO₂", a.current.nitrogen_dioxide, 190)
                        }
                    }
                }
            } else {
                Notice(symbol: "aqi.medium", title: "No reading", message: "No AQI for this place.")
            }
        }
    }

    private func row(_ name: String, _ v: Double?, _ full: Double) -> some View {
        VStack(spacing: 4) {
            HStack {
                Text(name).styled(t, 11, .semibold)
                Spacer()
                Text(v.map { String(format: "%.0f µg/m³", $0) } ?? "–").styled(t, 11, .regular, t.ink2)
            }
            Bar(progress: (v ?? 0) / full, height: 4)
        }
        .lineLimit(1).minimumScaleFactor(0.7)
    }
}

struct WindView: View {
    @Environment(\.theme) var t
    @Environment(\.fmt) var fmt
    var c: Ctx
    var body: some View {
        FeedView(feed: c.data.weather, what: "wind data") { w in
            let speed = fmt.wind(w.current.wind_speed_10m ?? 0), from = w.current.wind_direction_10m ?? 0
            ZStack {
                ForEach(0..<48, id: \.self) { i in
                    Rectangle().fill(t.ink.color.opacity(i % 12 == 0 ? 0 : 0.3)).frame(width: 1, height: i % 4 == 0 ? 7 : 4)
                        .offset(y: -66).rotationEffect(.degrees(Double(i) * 7.5))
                }
                ForEach(Array(["N", "E", "S", "W"].enumerated()), id: \.offset) { i, p in
                    let a = Double(i) * .pi / 2
                    Text(p).styled(t, 11, .bold, i == 0 ? t.accent : t.ink2).offset(x: sin(a) * 65, y: -cos(a) * 65)
                }
                // The arrow flies with the wind: it enters where the wind comes from.
                Image(systemName: "arrowtriangle.down.fill").font(.system(size: 13)).foregroundStyle(t.accent.color).widgetAccentable()
                    .offset(y: -49).rotationEffect(.degrees(from))
                VStack(spacing: 0) {
                    Text(speed.value).font(t.number(33)).lineLimit(1).minimumScaleFactor(0.6)
                    Text(speed.unit).styled(t, 11, .medium, t.ink2)
                    if let g = w.current.wind_gusts_10m { Text("gusts \(fmt.wind(g).value)").styled(t, 10, .medium, t.ink2) }
                }
                .frame(width: 76)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Wind \(speed.value) \(speed.unit) from \(ConditionsView.compassPoint(from))")
        }
    }
}

struct SunArc: View {
    @Environment(\.theme) var t
    var fraction: Double     // 0 at rise, 1 at set; outside = night
    var body: some View {
        GeometryReader { g in
            let w = g.size.width, base = g.size.height - 6, r = min(w / 2 - 8, base - 9)
            let mid = CGPoint(x: w / 2, y: base)
            let up = (0...1).contains(fraction)
            let arc = Path { $0.addArc(center: mid, radius: r, startAngle: .degrees(180), endAngle: .degrees(360), clockwise: false) }
            arc.stroke(t.track, style: StrokeStyle(lineWidth: 3, lineCap: .round, dash: [1, 6]))
            arc.trimmedPath(from: 0, to: min(1, max(0, fraction))).stroke(t.accent.color, style: StrokeStyle(lineWidth: 3, lineCap: .round))
            Rectangle().fill(t.ink.color.opacity(0.3)).frame(width: w, height: 1).position(x: w / 2, y: base)
            if up {
                let a = Double.pi * (1 - fraction)
                Circle().fill(t.accent.color).frame(width: 15, height: 15).widgetAccentable()
                    .background(Circle().fill(t.accent.color.opacity(0.28)).frame(width: 25, height: 25))
                    .position(x: mid.x + cos(a) * r, y: mid.y - sin(a) * r)
            } else {
                Image(systemName: "moon.fill").font(.system(size: 18)).foregroundStyle(t.ink2.color).position(x: w / 2, y: base - r * 0.42)
            }
        }
    }
}

struct SunView: View {
    @Environment(\.theme) var t
    var c: Ctx
    var body: some View {
        if let p = c.data.place {
            let f = Fmt(settings: c.data.settings, zone: p.zone)
            switch Sun.day(c.date, latitude: p.latitude, longitude: p.longitude, zone: p.zone) {
            case .normal(let rise, let fall):
                let frac = c.date.timeIntervalSince(rise) / fall.timeIntervalSince(rise)
                let length = Int(fall.timeIntervalSince(rise) / 60)
                if c.size == .small {
                    VStack(spacing: 6) {
                        Header(title: p.name)
                        SunArc(fraction: frac)
                        HStack {
                            Text(f.time(rise)); Spacer(); Text(f.time(fall))
                        }
                        .font(t.font(12, .semibold).monospacedDigit()).lineLimit(1).minimumScaleFactor(0.7)
                    }
                } else {
                    HStack(spacing: 20) {
                        SunArc(fraction: frac).frame(maxWidth: .infinity)
                        VStack(alignment: .leading, spacing: 9) {
                            Text(p.name).styled(t, 14, .semibold).lineLimit(1)
                            line("sunrise.fill", "Sunrise", f.time(rise))
                            line("sunset.fill", "Sunset", f.time(fall))
                            line("clock", "Daylight", "\(length / 60) h \(length % 60) min")
                        }
                        .frame(width: 140)
                    }
                    .frame(maxHeight: .infinity)
                }
            case .alwaysUp: Notice(symbol: "sun.max.fill", title: "Midnight sun", message: "The sun does not set in \(p.name) today.")
            case .alwaysDown: Notice(symbol: "moon.stars.fill", title: "Polar night", message: "The sun does not rise in \(p.name) today.")
            }
        } else {
            Notice(symbol: "mappin.and.ellipse", title: "Choose a city", message: "Open DeskWidgets to pick one.")
        }
    }

    private func line(_ symbol: String, _ name: String, _ value: String) -> some View {
        HStack(spacing: 7) {
            Image(systemName: symbol).font(.system(size: 13)).foregroundStyle(t.accent.color).frame(width: 18)
            VStack(alignment: .leading, spacing: 0) {
                Text(name).styled(t, 10.5, .medium, t.ink2)
                Text(value).styled(t, 13.5, .semibold)
            }
            .lineLimit(1).minimumScaleFactor(0.7)
        }
    }
}

struct MoonDisc: View {
    @Environment(\.theme) var t
    var elongation: Double
    var southern = false

    /// Lit area: one limb plus the elliptical terminator.
    private struct Lit: Shape {
        var elongation: Double
        func path(in r: CGRect) -> Path {
            let R = r.width / 2, c = CGPoint(x: r.midX, y: r.midY)
            let waxing = elongation <= 180, k = cos(elongation * .pi / 180)
            return Path { p in
                let steps = 60
                for i in 0...steps { // limb, top to bottom
                    let a = Double(i) / Double(steps) * .pi
                    let x = sin(a) * R * (waxing ? 1 : -1), y = -cos(a) * R
                    i == 0 ? p.move(to: CGPoint(x: c.x + x, y: c.y + y)) : p.addLine(to: CGPoint(x: c.x + x, y: c.y + y))
                }
                for i in 0...steps { // terminator, bottom to top
                    let a = .pi - Double(i) / Double(steps) * .pi
                    p.addLine(to: CGPoint(x: c.x + sin(a) * R * k * (waxing ? 1 : -1), y: c.y - cos(a) * R))
                }
                p.closeSubpath()
            }
        }
    }

    var body: some View {
        GeometryReader { g in
            let s = min(g.size.width, g.size.height)
            ZStack {
                Circle().fill(t.ink.color.opacity(0.13))
                let lit = t.isMono ? t.ink : (t.ink.luminance > 0.5 ? RGB(0xF4EFDF) : t.accent)
                ZStack {
                    Rectangle().fill(lit.color)
                    ForEach(0..<6, id: \.self) { i in
                        let m: [(Double, Double, Double)] = [(0.36, 0.3, 0.24), (0.6, 0.38, 0.17), (0.42, 0.58, 0.2), (0.68, 0.66, 0.13), (0.27, 0.72, 0.09), (0.74, 0.22, 0.08)]
                        Circle().fill(.black.opacity(0.09)).frame(width: s * m[i].2).position(x: s * m[i].0, y: s * m[i].1)
                    }
                }
                .clipShape(Lit(elongation: elongation)).widgetAccentable()
            }
            .frame(width: s, height: s).clipShape(Circle())
            .rotationEffect(.degrees(southern ? 180 : 0))
            .position(x: g.size.width / 2, y: g.size.height / 2)
        }
    }
}

struct MoonView: View {
    @Environment(\.theme) var t
    @Environment(\.fmt) var fmt
    var c: Ctx
    var body: some View {
        let e = Moon.elongation(c.date), south = (c.data.place?.latitude ?? 1) < 0
        let full = Moon.next(180, after: c.date), new = Moon.next(0, after: c.date)
        let days = Calendar.current.dateComponents([.day], from: Calendar.current.startOfDay(for: c.date), to: Calendar.current.startOfDay(for: full)).day ?? 0
        if c.size == .small {
            VStack(spacing: 7) {
                MoonDisc(elongation: e, southern: south).frame(maxHeight: .infinity)
                VStack(spacing: 1) {
                    Text(Moon.name(c.date)).styled(t, 13, .semibold)
                    Text(days == 0 ? "Full moon today" : "Full in \(days) \(days == 1 ? "day" : "days")").styled(t, 11, .regular, t.ink2)
                }
                .lineLimit(1).minimumScaleFactor(0.7)
            }
        } else {
            HStack(spacing: 24) {
                MoonDisc(elongation: e, southern: south).frame(width: 128)
                VStack(alignment: .leading, spacing: 4) {
                    Text(Moon.name(c.date)).styled(t, 19, .semibold)
                    Text("\(Int((Moon.illumination(c.date) * 100).rounded()))% lit").styled(t, 14, .medium, t.accent)
                    Spacer(minLength: 0)
                    pair("Next full", full); pair("Next new", new)
                }
                .lineLimit(1).minimumScaleFactor(0.7)
                .padding(.vertical, 6)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }
    private func pair(_ a: String, _ d: Date) -> some View {
        HStack { Text(a).styled(t, 12, .regular, t.ink2); Spacer(); Text(fmt.template("EEEdMMM", d)).styled(t, 12, .semibold) }
    }
}
