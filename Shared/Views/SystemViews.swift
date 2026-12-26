import SwiftUI

/// System widgets are snapshots; the time of the reading is always visible.
struct AsOf: View {
    @Environment(\.theme) var t
    @Environment(\.fmt) var fmt
    var date: Date
    var kind: WidgetKind
    var body: some View {
        Button(intent: RefreshIntent(kind)) {
            HStack(spacing: 4) {
                Text("At \(fmt.time(date))")
                Image(systemName: "arrow.clockwise").font(.system(size: 8.5, weight: .bold))
            }
            .styled(t, 10.5, .medium, t.ink2).lineLimit(1).contentShape(Rectangle())
        }
        .buttonStyle(.plain).accessibilityLabel("Refresh. Reading from \(fmt.time(date))")
    }
}

struct BatteryView: View {
    @Environment(\.theme) var t
    var c: Ctx
    var body: some View {
        if let b = c.data.battery {
            let color = b.percent <= 10 && !b.pluggedIn ? t.bad : b.percent <= 20 && !b.pluggedIn ? t.warn : b.charging ? t.good : t.accent
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: 2) {
                    RoundedRectangle(cornerRadius: t.corner == 0 ? 0 : 7).strokeBorder(t.ink.color.opacity(0.45), lineWidth: 1.5)
                        .overlay(alignment: .leading) {
                            RoundedRectangle(cornerRadius: t.corner == 0 ? 0 : 4).fill(color.color)
                                .frame(width: max(4, 59 * CGFloat(b.percent) / 100)).padding(3.5).widgetAccentable()
                        }
                        .frame(width: 66, height: 30)
                    RoundedRectangle(cornerRadius: 1.5).fill(t.ink.color.opacity(0.45)).frame(width: 3, height: 10)
                    if b.pluggedIn { Image(systemName: b.charging ? "bolt.fill" : "powerplug.fill").font(.system(size: 13)).foregroundStyle(color.color).padding(.leading, 5) }
                }
                Spacer(minLength: 0)
                HStack(alignment: .firstTextBaseline, spacing: 1) {
                    Text("\(b.percent)").font(t.number(46))
                    Text("%").styled(t, 18, .medium, t.ink2)
                }
                .lineLimit(1)
                Text(status(b)).styled(t, 12, .medium).lineLimit(1).minimumScaleFactor(0.7)
                Spacer(minLength: 0)
                AsOf(date: c.data.loadedAt, kind: .battery)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        } else {
            Notice(symbol: "powerplug.fill", title: "No battery", message: "This Mac runs on mains power.")
        }
    }

    private func status(_ b: BatteryInfo) -> String {
        let time = b.minutesLeft.map { "\($0 / 60) h \($0 % 60) min" }
        if b.charging { return time.map { "Full in \($0)" } ?? "Charging" }
        if b.pluggedIn { return b.percent >= 100 ? "Fully charged" : "Plugged in, not charging" }
        return time.map { "\($0) left" } ?? "On battery"
    }
}

struct SystemView: View {
    @Environment(\.theme) var t
    var c: Ctx
    var body: some View {
        if let s = c.data.system {
            if c.size == .small {
                VStack(alignment: .leading, spacing: 9) {
                    Header(title: "System", symbol: "cpu")
                    Spacer(minLength: 0)
                    meter("CPU", s.cpu); meter("Memory", s.memoryFraction)
                    Spacer(minLength: 0)
                    AsOf(date: c.data.loadedAt, kind: .system)
                }
            } else {
                HStack(spacing: 16) {
                    gauge("CPU", s.cpu); gauge("Memory", s.memoryFraction)
                    VStack(alignment: .leading, spacing: 6) {
                        fact("Memory", String(format: "%.1f of %.0f GB", Double(s.memoryUsed) / 1_073_741_824, Double(s.memoryTotal) / 1_073_741_824))
                        fact("Thermal", s.thermalText)
                        fact("Cores", "\(s.cores)")
                        Spacer(minLength: 0)
                        AsOf(date: c.data.loadedAt, kind: .system)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        } else { Notice(symbol: "cpu", title: "No reading", message: "macOS returned no data.") }
    }

    private func level(_ v: Double) -> RGB { v > 0.9 ? t.bad : v > 0.75 ? t.warn : t.accent }

    private func meter(_ name: String, _ v: Double?) -> some View {
        VStack(spacing: 4) {
            HStack(alignment: .firstTextBaseline) {
                Text(name).styled(t, 12, .medium)
                Spacer()
                Text(v.map { "\(Int(($0 * 100).rounded()))%" } ?? "–").font(t.number(16))
            }
            .lineLimit(1).minimumScaleFactor(0.7)
            Bar(progress: v ?? 0, height: 7, color: level(v ?? 0))
        }
    }

    private func gauge(_ name: String, _ v: Double?) -> some View {
        VStack(spacing: 5) {
            Ring(progress: v ?? 0, width: 8, color: level(v ?? 0)) {
                Text(v.map { "\(Int(($0 * 100).rounded()))%" } ?? "–").font(t.number(21)).lineLimit(1).minimumScaleFactor(0.5)
            }
            Text(name).styled(t, 12, .medium, t.ink2)
        }
        .frame(width: 96)
    }

    private func fact(_ a: String, _ b: String) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(a).styled(t, 10, .medium, t.ink2)
            Text(b).styled(t, 12.5, .semibold)
        }
        .lineLimit(1).minimumScaleFactor(0.6)
    }
}

struct StorageView: View {
    @Environment(\.theme) var t
    var c: Ctx
    var body: some View {
        if let s = c.data.storage {
            let color = s.fraction > 0.95 ? t.bad : s.fraction > 0.85 ? t.warn : t.accent
            if c.size == .small {
                VStack(alignment: .leading, spacing: 0) {
                    Header(title: s.name, symbol: "internaldrive")
                    Spacer(minLength: 0)
                    Text(Fmt.bytes(s.available)).font(t.number(31)).lineLimit(1).minimumScaleFactor(0.5)
                    Text("free of \(Fmt.bytes(s.total))").styled(t, 12, .regular, t.ink2).lineLimit(1).minimumScaleFactor(0.7)
                    Spacer(minLength: 0)
                    Bar(progress: s.fraction, height: 10, color: color)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            } else {
                VStack(alignment: .leading, spacing: 0) {
                    Header(title: s.name, symbol: "internaldrive", trailing: "\(Int(s.fraction * 100))% used")
                    Spacer(minLength: 0)
                    HStack(alignment: .firstTextBaseline, spacing: 6) {
                        Text(Fmt.bytes(s.available)).font(t.number(40))
                        Text("available").styled(t, 14, .medium, t.ink2)
                    }
                    .lineLimit(1).minimumScaleFactor(0.6)
                    Spacer(minLength: 0)
                    Bar(progress: s.fraction, height: 16, color: color)
                    HStack {
                        Text("\(Fmt.bytes(s.used)) used"); Spacer(); Text("\(Fmt.bytes(s.total)) total")
                    }
                    .styled(t, 11, .medium, t.ink2).padding(.top, 6)
                }
            }
        } else { Notice(symbol: "internaldrive", title: "No reading", message: "macOS returned no data.") }
    }
}

struct MacView: View {
    @Environment(\.theme) var t
    var c: Ctx

    static func uptime(_ from: Date, _ to: Date) -> String {
        let m = max(0, Int(to.timeIntervalSince(from) / 60)), d = m / 1440, h = m / 60 % 24
        return d > 0 ? "\(d) d \(h) h" : h > 0 ? "\(h) h \(m % 60) min" : "\(m) min"
    }

    var body: some View {
        if let s = c.data.system {
            HStack(spacing: 18) {
                VStack(alignment: .leading, spacing: 3) {
                    Image(systemName: s.model.hasPrefix("MacBook") || c.data.battery != nil ? "laptopcomputer" : "desktopcomputer")
                        .font(.system(size: 34, weight: .light)).foregroundStyle(t.accent.color).widgetAccentable()
                    Spacer(minLength: 0)
                    Text(s.chip).styled(t, 18, .semibold).lineLimit(2).minimumScaleFactor(0.7)
                    Text(s.model).styled(t, 11, .regular, t.ink2).lineLimit(1)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                VStack(spacing: 0) {
                    row("macOS", s.osVersion); divider
                    row("Memory", "\(Int((Double(s.memoryTotal) / 1_073_741_824).rounded())) GB"); divider
                    row("Cores", "\(s.cores)"); divider
                    row("Up for", s.bootTime.map { Self.uptime($0, c.date) } ?? "–")
                }
                .frame(width: 176)
            }
        } else { Notice(symbol: "laptopcomputer", title: "No reading", message: "macOS returned no data.") }
    }

    private var divider: some View { Rectangle().fill(t.track).frame(height: 1) }
    private func row(_ a: String, _ b: String) -> some View {
        HStack { Text(a).styled(t, 12, .regular, t.ink2); Spacer(); Text(b).styled(t, 13, .semibold) }
            .lineLimit(1).minimumScaleFactor(0.7).frame(maxHeight: .infinity)
    }
}
