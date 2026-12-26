import SwiftUI

/// Left-to-right wrapping layout for cards of different widths.
struct Flow: Layout {
    var spacing: CGFloat = 24
    private func rows(_ width: CGFloat, _ subs: Subviews) -> [(items: [(Int, CGSize)], height: CGFloat)] {
        var out: [(items: [(Int, CGSize)], height: CGFloat)] = [], x: CGFloat = 0
        for i in subs.indices {
            let s = subs[i].sizeThatFits(.unspecified)
            if out.isEmpty || x + s.width > width { out.append(([], 0)); x = 0 }
            out[out.count - 1].items.append((i, s))
            out[out.count - 1].height = max(out[out.count - 1].height, s.height)
            x += s.width + spacing
        }
        return out
    }
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let w = proposal.width ?? 1000, r = rows(w, subviews)
        return CGSize(width: w, height: r.map(\.height).reduce(0, +) + CGFloat(max(0, r.count - 1)) * spacing)
    }
    func placeSubviews(in b: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var y = b.minY
        for r in rows(b.width, subviews) {
            var x = b.minX
            for (i, s) in r.items {
                subviews[i].place(at: CGPoint(x: x, y: y), proposal: .init(s))
                x += s.width + spacing
            }
            y += r.height + spacing
        }
    }
}

/// A preview fed by the same loader as the real widget.
struct LivePreview: View {
    @EnvironmentObject var model: AppModel
    var kind: WidgetKind
    var size: WidgetSize
    var theme: ThemeID?
    var sample: Bool
    @State private var data: WidgetData?

    private struct Trigger: Hashable { var rev: Int; var sample: Bool }

    var body: some View {
        TimelineView(.periodic(from: Calendar.current.dateInterval(of: .minute, for: Date())!.start, by: isTimer ? 5 : 60)) { tl in
            var options = WidgetOptions()
            let _ = options.theme = theme
            WidgetPreviewCard(c: Ctx(kind: kind, size: size, date: max(tl.date, data?.loadedAt ?? tl.date), options: options, data: shown))
                .opacity(data == nil && !sample ? 0.4 : 1)
        }
        .task(id: Trigger(rev: model.revision, sample: sample)) {
            if !sample { data = await DataLoader.load(kind, WidgetOptions(theme: theme)) }
        }
    }

    private var isTimer: Bool { [.timer, .pomodoro].contains(kind) }
    private var shown: WidgetData {
        if sample { return SampleData.make(settings: model.settings) }
        var d = data ?? WidgetData()
        d.settings = model.settings
        return d
    }
}

struct GalleryCard: View {
    var kind: WidgetKind
    var theme: ThemeID?
    var sample: Bool
    @State var size: WidgetSize

    init(kind: WidgetKind, theme: ThemeID?, sample: Bool) {
        self.kind = kind; self.theme = theme; self.sample = sample
        _size = State(initialValue: kind.sizes[0])
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            LivePreview(kind: kind, size: size, theme: theme, sample: sample)
                .shadow(color: .black.opacity(0.14), radius: 9, y: 4)
            HStack(spacing: 6) {
                Text(kind.title).font(.headline).lineLimit(1)
                Spacer(minLength: 0)
                if kind.sizes.count > 1 {
                    Picker("Size", selection: $size) { ForEach(kind.sizes) { Text($0.letter).tag($0) } }
                        .pickerStyle(.segmented).labelsHidden().controlSize(.mini).fixedSize()
                }
            }
            Text(kind.about).font(.caption).foregroundStyle(.secondary).lineLimit(2, reservesSpace: true)
        }
        .frame(width: size.points.width, alignment: .leading)
    }
}

struct GalleryView: View {
    @EnvironmentObject var model: AppModel
    @State private var category: WidgetCategory?
    @State private var theme: ThemeID?
    @State private var sample = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 34) {
                if !model.settings.onboarded { SetupCard() }
                ForEach(WidgetCategory.allCases.filter { category == nil || $0 == category }) { cat in
                    VStack(alignment: .leading, spacing: 16) {
                        Text(cat.rawValue).font(.title2.bold())
                        Flow { ForEach(WidgetKind.of(cat)) { GalleryCard(kind: $0, theme: theme, sample: sample) } }
                    }
                }
            }
            .padding(28)
        }
        .toolbar {
            Picker("Category", selection: $category) {
                Text("All categories").tag(WidgetCategory?.none)
                Divider()
                ForEach(WidgetCategory.allCases) { Label($0.rawValue, systemImage: $0.symbol).tag(WidgetCategory?.some($0)) }
            }
            Picker("Preview theme", selection: $theme) {
                Text("Default (\(model.settings.defaultTheme.name))").tag(ThemeID?.none)
                Divider()
                ForEach(ThemeID.allCases) { Text($0.name).tag(ThemeID?.some($0)) }
            }
            Toggle("Sample data", isOn: $sample).help("Preview with invented content instead of yours")
        }
    }
}

struct SetupCard: View {
    @EnvironmentObject var model: AppModel
    var body: some View {
        HStack(alignment: .center, spacing: 18) {
            Image(systemName: "square.grid.2x2.fill").font(.system(size: 34)).foregroundStyle(.tint)
            VStack(alignment: .leading, spacing: 3) {
                Text("Set up what your widgets show").font(.headline)
                Text("Pick a city for weather and sun times, and allow Calendar and Reminders if you want them. Everything else works now.")
                    .foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            }
            Spacer()
            Button("Choose city") { model.section = .weather }.buttonStyle(.borderedProminent)
            Button("Calendar access") { model.section = .permissions }
            Button { model.edit(.settings) { $0.onboarded = true } } label: { Image(systemName: "xmark") }.buttonStyle(.plain).help("Dismiss")
        }
        .padding(18)
        .background(.quaternary.opacity(0.5), in: RoundedRectangle(cornerRadius: 14))
    }
}

struct ThemesView: View {
    @EnvironmentObject var model: AppModel

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 26) {
                Text("The default applies to every widget set to “Same as app”. To give one widget its own theme, right-click it on the desktop and choose Edit.")
                    .foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                Flow(spacing: 26) { ForEach(ThemeID.allCases) { card($0) } }
                Divider()
                custom
            }
            .padding(28)
        }
    }

    private func card(_ id: ThemeID) -> some View {
        let selected = model.settings.defaultTheme == id
        var o = WidgetOptions(); o.theme = id
        var d = WidgetData(); d.settings = model.settings
        return Button { model.edit(.settings) { $0.defaultTheme = id } } label: {
            VStack(alignment: .leading, spacing: 9) {
                HStack(spacing: 10) {
                    WidgetPreviewCard(c: Ctx(kind: .digitalClock, size: .small, date: Date(), options: o, data: d))
                    WidgetPreviewCard(c: Ctx(kind: .month, size: .small, date: Date(), options: o, data: d))
                }
                .padding(6)
                .overlay(RoundedRectangle(cornerRadius: 27).strokeBorder(selected ? AnyShapeStyle(.tint) : AnyShapeStyle(.clear), lineWidth: 3))
                HStack {
                    VStack(alignment: .leading, spacing: 1) {
                        Text(id.name).font(.headline)
                        Text(id.blurb).font(.caption).foregroundStyle(.secondary)
                    }
                    Spacer()
                    if selected { Label("Default", systemImage: "checkmark.circle.fill").foregroundStyle(.tint).font(.callout) }
                }
                .padding(.horizontal, 8)
            }
            .frame(width: 362).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private func color(_ path: WritableKeyPath<CustomTheme, UInt32>) -> Binding<Color> {
        Binding { RGB(model.settings.customTheme[keyPath: path]).color } set: { c in
            guard let n = NSColor(c).usingColorSpace(.sRGB) else { return }
            func b(_ v: CGFloat) -> UInt32 { UInt32(max(0, min(255, (v * 255).rounded()))) }
            let hex = b(n.redComponent) << 16 | b(n.greenComponent) << 8 | b(n.blueComponent)
            model.edit(.settings) { $0.customTheme[keyPath: path] = hex }
        }
    }

    private var custom: some View {
        let theme = Theme.make(.custom, dark: true, custom: model.settings.customTheme)
        let worst = theme.background.map { min(theme.ink2.contrast(on: $0), theme.accent.contrast(on: $0) * 1.5) }.min()!
        return VStack(alignment: .leading, spacing: 14) {
            Text("My theme").font(.title2.bold())
            HStack(spacing: 24) {
                ColorPicker("Top", selection: color(\.top), supportsOpacity: false)
                ColorPicker("Bottom", selection: color(\.bottom), supportsOpacity: false)
                ColorPicker("Text", selection: color(\.ink), supportsOpacity: false)
                ColorPicker("Accent", selection: color(\.accent), supportsOpacity: false)
                Picker("Type", selection: model.setting(\.customTheme.font)) {
                    Text("Standard").tag(ThemeFont.standard); Text("Rounded").tag(ThemeFont.rounded)
                    Text("Serif").tag(ThemeFont.serif); Text("Mono").tag(ThemeFont.mono)
                }
                .fixedSize()
            }
            if worst < 4.5 {
                Label("Text may be hard to read with these colours.", systemImage: "exclamationmark.triangle").foregroundStyle(.orange)
            }
        }
    }
}
