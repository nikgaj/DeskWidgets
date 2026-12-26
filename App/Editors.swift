import SwiftUI

struct AddRow: View {
    var prompt: String
    var add: (String) -> Void
    @State private var text = ""
    private func submit() {
        let s = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if !s.isEmpty { add(s) }
        text = ""
    }
    var body: some View {
        HStack {
            TextField(prompt, text: $text, prompt: Text(prompt)).labelsHidden().onSubmit(submit)
            Button("Add", action: submit).disabled(text.trimmingCharacters(in: .whitespaces).isEmpty)
        }
    }
}

struct SymbolPicker: View {
    @Binding var symbol: String
    @State private var open = false
    static let choices = ["star.fill", "heart.fill", "flame.fill", "book.fill", "figure.run", "figure.walk", "figure.flexibility", "dumbbell.fill",
                          "leaf.fill", "drop.fill", "bed.double.fill", "moon.fill", "sun.max.fill", "airplane", "tram.fill", "car.fill",
                          "gift.fill", "birthday.cake.fill", "graduationcap.fill", "briefcase.fill", "house.fill", "music.note", "paintbrush.fill", "pencil",
                          "brain.head.profile", "pills.fill", "fork.knife", "cup.and.saucer.fill", "gamecontroller.fill", "ticket.fill", "flag.fill", "checkmark"]
    var body: some View {
        Button { open = true } label: { Image(systemName: symbol).frame(width: 22, height: 22) }
            .help("Change symbol").accessibilityLabel("Change symbol")
            .popover(isPresented: $open) {
                LazyVGrid(columns: Array(repeating: GridItem(.fixed(34)), count: 8), spacing: 6) {
                    ForEach(Self.choices, id: \.self) { s in
                        Button { symbol = s; open = false } label: {
                            Image(systemName: s).frame(width: 30, height: 30)
                                .background(s == symbol ? AnyShapeStyle(.tint.opacity(0.25)) : AnyShapeStyle(.clear), in: RoundedRectangle(cornerRadius: 6))
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(12)
            }
    }
}

/// Text field that commits as you type but keeps its own copy, so store reloads never move the cursor.
struct LiveField: View {
    var title: String
    var value: String
    var axis: Axis = .horizontal
    var commit: (String) -> Void
    @State private var text: String
    init(_ title: String, _ value: String, axis: Axis = .horizontal, commit: @escaping (String) -> Void) {
        self.title = title; self.value = value; self.axis = axis; self.commit = commit
        _text = State(initialValue: value)
    }
    var body: some View {
        TextField(title, text: $text, prompt: Text(title), axis: axis).labelsHidden()
            .onChange(of: text) { _, new in if new != value { commit(new) } }
    }
}

extension Array where Element: Identifiable {
    mutating func with(_ id: Element.ID, _ change: (inout Element) -> Void) {
        if let i = firstIndex(where: { $0.id == id }) { change(&self[i]) }
    }
}

struct TodoEditor: View {
    @EnvironmentObject var model: AppModel
    var body: some View {
        Pane(preview: [(.todo, .medium), (.todo, .large)]) {
            SwiftUI.Section { AddRow(prompt: "New to-do") { t in model.edit(.todos) { $0.append(TodoItem(title: t)) } } }
            SwiftUI.Section {
                if model.todos.isEmpty { Text("Nothing here yet.").foregroundStyle(.secondary) }
                List {
                    ForEach(model.todos) { item in
                        HStack {
                            Toggle("Done", isOn: Binding { item.done } set: { v in model.edit(.todos) { $0.with(item.id) { $0.done = v; $0.completedAt = v ? Date() : nil } } }).labelsHidden().toggleStyle(.checkbox)
                            LiveField("To-do", item.title) { v in model.edit(.todos) { $0.with(item.id) { $0.title = v } } }.strikethrough(item.done)
                            Button { model.edit(.todos) { $0.with(item.id) { $0.important.toggle() } } } label: {
                                Image(systemName: item.important ? "exclamationmark.circle.fill" : "exclamationmark.circle").foregroundStyle(item.important ? AnyShapeStyle(.orange) : AnyShapeStyle(.secondary))
                            }
                            .buttonStyle(.plain).help("Important").accessibilityLabel("Important")
                            RemoveButton { model.edit(.todos) { $0.removeAll { $0.id == item.id } } }
                        }
                    }
                    .onMove { a, b in model.edit(.todos) { $0.move(fromOffsets: a, toOffset: b) } }
                }
            } footer: {
                HStack {
                    Text("Finished items leave the widget at midnight.").foregroundStyle(.secondary)
                    Spacer()
                    if model.todos.contains(where: \.done) { Button("Clear finished") { model.edit(.todos) { $0.removeAll(where: \.done) } } }
                }
            }
        }
    }
}

struct HabitEditor: View {
    @EnvironmentObject var model: AppModel
    var body: some View {
        Pane(preview: [(.habits, .medium), (.habits, .small)]) {
            SwiftUI.Section { AddRow(prompt: "New habit") { t in model.edit(.habits) { $0.append(Habit(name: t)) } } }
            SwiftUI.Section {
                if model.habits.isEmpty { Text("Nothing here yet.").foregroundStyle(.secondary) }
                List {
                    ForEach(model.habits) { h in
                        HStack {
                            SymbolPicker(symbol: Binding { h.symbol } set: { v in model.edit(.habits) { $0.with(h.id) { $0.symbol = v } } })
                            LiveField("Habit", h.name) { v in model.edit(.habits) { $0.with(h.id) { $0.name = v } } }
                            Text("\(h.streak(asOf: Date())) day streak").foregroundStyle(.secondary).fixedSize()
                            Toggle("Today", isOn: Binding { h.isDone(on: Date()) } set: { _ in model.edit(.habits) { $0.with(h.id) { $0.toggle(on: Date()) } } }).toggleStyle(.checkbox).fixedSize()
                            RemoveButton { model.edit(.habits) { $0.removeAll { $0.id == h.id } } }
                        }
                    }
                    .onMove { a, b in model.edit(.habits) { $0.move(fromOffsets: a, toOffset: b) } }
                }
            }
        }
    }
}

struct NoteEditor: View {
    @EnvironmentObject var model: AppModel
    @State private var selected: UUID?
    @State private var draft = ""

    private var current: Note? { model.notes.first { $0.id == selected } ?? model.notes.first }

    var body: some View {
        HStack(spacing: 0) {
            VStack(spacing: 0) {
                List(selection: $selected) {
                    ForEach(model.notes) { n in
                        VStack(alignment: .leading) {
                            Text(n.title.isEmpty ? "Untitled" : n.title).lineLimit(1)
                            Text(n.body.isEmpty ? "Empty" : n.body).font(.caption).foregroundStyle(.secondary).lineLimit(1)
                        }
                        .tag(n.id)
                        .contextMenu { Button("Delete", role: .destructive) { delete(n.id) } }
                    }
                    .onMove { a, b in model.edit(.notes) { $0.move(fromOffsets: a, toOffset: b) } }
                }
                HStack {
                    Button("New note", systemImage: "plus") {
                        let n = Note(title: "New note", body: "")
                        model.edit(.notes) { $0.insert(n, at: 0) }
                        selected = n.id
                    }
                    Spacer()
                    if let c = current { Button("Delete", systemImage: "trash") { delete(c.id) }.labelStyle(.iconOnly).help("Delete note") }
                }
                .padding(10)
            }
            .frame(width: 230)
            Divider()
            if let n = current {
                VStack(alignment: .leading, spacing: 12) {
                    LiveField("Title", n.title) { v in model.edit(.notes) { $0.with(n.id) { $0.title = v; $0.modified = Date() } } }
                        .textFieldStyle(.plain).font(.title2.bold())
                    TextEditor(text: $draft).font(.body).scrollContentBackground(.hidden)
                        .onChange(of: draft) { _, v in if v != n.body { model.edit(.notes) { $0.with(n.id) { $0.body = v; $0.modified = Date() } } } }
                    HStack { Spacer(); LivePreview(kind: .notes, size: .medium, theme: nil, sample: false) }
                    Text("A widget shows the first note unless you pick another when you edit it.").font(.caption).foregroundStyle(.secondary)
                }
                .padding(20)
                .id(n.id)
                .onChange(of: n.id, initial: true) { draft = n.body }
            } else {
                ContentUnavailableView("No notes", systemImage: "note.text", description: Text("Create one to pin it to your desktop."))
            }
        }
    }
    private func delete(_ id: UUID) { model.edit(.notes) { $0.removeAll { $0.id == id } } }
}

struct CountdownEditor: View {
    @EnvironmentObject var model: AppModel
    var body: some View {
        Pane(preview: [(.countdown, .medium), (.countdown, .large)]) {
            SwiftUI.Section {
                AddRow(prompt: "New countdown") { t in
                    let day = Calendar.current.date(byAdding: .day, value: 30, to: Calendar.current.startOfDay(for: Date()))!
                    model.edit(.countdowns) { $0.append(CountdownItem(title: t, date: day)) }
                }
            }
            SwiftUI.Section {
                if model.countdowns.isEmpty { Text("Nothing here yet.").foregroundStyle(.secondary) }
                ForEach(model.countdowns) { i in
                    HStack {
                        SymbolPicker(symbol: Binding { i.symbol } set: { v in model.edit(.countdowns) { $0.with(i.id) { $0.symbol = v } } })
                        LiveField("Title", i.title) { v in model.edit(.countdowns) { $0.with(i.id) { $0.title = v } } }
                        DatePicker("Date", selection: Binding { i.date } set: { v in model.edit(.countdowns) { $0.with(i.id) { $0.date = v } } }, displayedComponents: .date).labelsHidden()
                        Toggle("Yearly", isOn: Binding { i.yearly } set: { v in model.edit(.countdowns) { $0.with(i.id) { $0.yearly = v } } }).toggleStyle(.checkbox).fixedSize()
                        RemoveButton { model.edit(.countdowns) { $0.removeAll { $0.id == i.id } } }
                    }
                }
            }
        }
    }
}

struct CounterEditor: View {
    @EnvironmentObject var model: AppModel
    var body: some View {
        Pane(preview: [(.counter, .small)]) {
            SwiftUI.Section { AddRow(prompt: "New counter") { t in model.edit(.counters) { $0.append(Counter(name: t)) } } }
            SwiftUI.Section {
                if model.counters.isEmpty { Text("Nothing here yet.").foregroundStyle(.secondary) }
                ForEach(model.counters) { k in
                    HStack {
                        LiveField("Name", k.name) { v in model.edit(.counters) { $0.with(k.id) { $0.name = v } } }
                        Stepper("\(k.value)", value: Binding { k.value } set: { v in model.edit(.counters) { $0.with(k.id) { $0.value = v } } }).fixedSize()
                        Stepper("Step \(k.step)", value: Binding { k.step } set: { v in model.edit(.counters) { $0.with(k.id) { $0.step = v } } }, in: 1...1000).fixedSize()
                        Button("Zero") { model.edit(.counters) { $0.with(k.id) { $0.value = 0 } } }
                        RemoveButton { model.edit(.counters) { $0.removeAll { $0.id == k.id } } }
                    }
                }
            }
        }
    }
}

struct PhotoEditor: View {
    @EnvironmentObject var model: AppModel
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                HStack {
                    Text("Widgets rotate through these daily, or show the one you pick when you edit the widget.").foregroundStyle(.secondary)
                    Spacer()
                    Button("Add photos…", systemImage: "plus") { model.addPhotos() }.buttonStyle(.borderedProminent)
                }
                if model.photos.isEmpty {
                    ContentUnavailableView("No photos", systemImage: "photo", description: Text("Reduced copies are kept in the app's private folder. Your originals are not changed."))
                        .frame(maxWidth: .infinity, minHeight: 300)
                }
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 190), spacing: 18)], spacing: 18) {
                    ForEach(model.photos) { p in
                        VStack(alignment: .leading, spacing: 8) {
                            Color.clear.aspectRatio(1.3, contentMode: .fit)
                                .overlay { if let i = NSImage(contentsOf: model.store.mediaURL(p.file)) { Image(nsImage: i).resizable().scaledToFill() } }
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                            HStack {
                                LiveField("Caption (optional)", p.caption) { v in model.edit(.photos) { $0.with(p.id) { $0.caption = v } } }
                                RemoveButton { model.remove(p) }
                            }
                        }
                    }
                }
            }
            .padding(28)
        }
    }
}

struct LauncherEditor: View {
    @EnvironmentObject var model: AppModel
    var body: some View {
        Pane(preview: [(.launcher, .medium), (.launcher, .small)]) {
            SwiftUI.Section {
                List {
                    ForEach(model.launcher) { a in
                        HStack {
                            if let i = NSImage(contentsOf: model.store.mediaURL(a.iconFile)) { Image(nsImage: i).resizable().frame(width: 24, height: 24) }
                            Text(a.name); Spacer()
                            RemoveButton { model.edit(.launcher) { $0.removeAll { $0.id == a.id } } }
                        }
                    }
                    .onMove { a, b in model.edit(.launcher) { $0.move(fromOffsets: a, toOffset: b) } }
                }
                Button("Add apps…", systemImage: "plus") { model.addApps() }
            } footer: {
                Text("Medium shows up to eight apps. A click passes through DeskWidgets, which opens the app and hides again.").foregroundStyle(.secondary)
            }
        }
    }
}
