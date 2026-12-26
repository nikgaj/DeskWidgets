import SwiftUI

@main
struct DeskWidgetsApp: App {
    @StateObject private var model = AppModel.shared

    var body: some Scene {
        Window("DeskWidgets", id: "main") {
            RootView()
                .environmentObject(model)
                .frame(minWidth: 860, minHeight: 560)
                .onOpenURL { model.handle($0) }
                .task { await model.calendarChanged() }
        }
        .defaultSize(width: 1180, height: 780)
        .commands { CommandGroup(replacing: .newItem) {} }
    }
}

struct RootView: View {
    @EnvironmentObject var model: AppModel

    var body: some View {
        NavigationSplitView {
            List(selection: $model.section) {
                ForEach(Section.library) { row($0) }
                SwiftUI.Section("Your content") { ForEach(Section.content) { row($0) } }
                SwiftUI.Section("Sources") { ForEach(Section.sources) { row($0) } }
            }
            .navigationSplitViewColumnWidth(min: 190, ideal: 210)
        } detail: {
            VStack(spacing: 0) {
                if !model.storageReady {
                    Label("The shared folder is unavailable, so widgets can't see your data. Rebuild with a valid signing team.", systemImage: "exclamationmark.triangle.fill")
                        .padding(10).frame(maxWidth: .infinity).background(.yellow.opacity(0.25))
                }
                detail.frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .navigationTitle((model.section ?? .gallery).title)
        }
    }

    private func row(_ s: Section) -> some View { Label(s.title, systemImage: s.symbol).tag(s) }

    @ViewBuilder private var detail: some View {
        switch model.section ?? .gallery {
        case .gallery: GalleryView()
        case .themes: ThemesView()
        case .help: HelpView()
        case .weather: WeatherSettings()
        case .clocks: ClockSettings()
        case .permissions: PermissionSettings()
        case .focus: FocusSettings()
        case .rates: RateSettings()
        case .todo: TodoEditor()
        case .habits: HabitEditor()
        case .notes: NoteEditor()
        case .countdowns: CountdownEditor()
        case .counters: CounterEditor()
        case .photos: PhotoEditor()
        case .launcher: LauncherEditor()
        }
    }
}
