import PhotosUI
import SwiftUI
import WidgetKit

struct TimetableEditor: View {
    @Environment(\.dismiss) private var dismiss
    @State private var rooms = TimetableRooms.values
    @State private var accents = CourseAccents.values
    @State private var errorMessage: String?
    @State private var photo: PhotosPickerItem?
    @State private var reading = false
    @State private var suggestions: [Suggestion] = []
    @State private var importDetails: TimetableScreenshot?
    @State private var mapRoom: String?

    let timetable: [TimetableClass]?
    let term: TimetableTerm
    let selectedSlot: TimetableSlot?
    let allowsImport: Bool
    let onSaved: () -> Void

    init(timetable: [TimetableClass]?, term: TimetableTerm = .current(), slot: TimetableSlot? = nil,
         photo: PhotosPickerItem? = nil, allowsImport: Bool = true, onSaved: @escaping () -> Void) {
        self.timetable = timetable
        self.term = term
        selectedSlot = slot
        self.allowsImport = allowsImport
        self.onSaved = onSaved
        _photo = State(initialValue: photo)
    }

    private var currentClasses: [TimetableClass] {
        (timetable ?? []).filter { lesson in
            term.includes(lesson) && (selectedSlot.map { lesson.slots.contains($0) } ?? true)
        }.sorted { $0.name < $1.name }
    }

    var body: some View {
        NavigationStack {
            Form {
                Group {
                    if selectedSlot == nil && allowsImport {
                        importSection
                    } else if let errorMessage {
                        Text(errorMessage).font(.footnote).foregroundStyle(MyTactTheme.ColorToken.urgent)
                    }

                    if let importDetails {
                        Section {
                            ForEach($suggestions) { $suggestion in
                                suggestionRow($suggestion)
                            }
                        } header: {
                            Text("読み取り結果を確認")
                        } footer: {
                            let unmatched = suggestions.filter { $0.matches.isEmpty }.count
                            VStack(alignment: .leading, spacing: 3) {
                                if let label = importDetails.termLabel { Text("画像の学期：\(label)") }
                                if isDifferentAcademicYear(importDetails) {
                                    Text("画像の年度が選択した年度と異なります。登録するコマを選んでください。")
                                }
                                Text("表示中の学期のTACT時間割に曜日・時限で照合しています。保存前に授業名と教室を確認してください。")
                                if importDetails.unregisteredCount > 0 {
                                    Text("画像で教室が未登録：\(importDetails.unregisteredCount)コマ")
                                }
                                if unmatched > 0 { Text("TACTに照合先なし：\(unmatched)コマ") }
                            }
                        }
                        Section {
                            Button("読み取り結果を登録") { applySuggestions() }
                                .buttonStyle(MyTactPrimaryButtonStyle())
                                .disabled(!suggestions.contains(where: \.canSave))
                        }
                        .listRowBackground(Color.clear)
                        .listRowInsets(EdgeInsets())
                    } else {
                        if currentClasses.isEmpty {
                            Section {
                                Text(timetable == nil ? "TACTと同期すると、履修中の授業が表示されます。" : "この学期の曜日・時限を読み取れた授業はありません。")
                                    .foregroundStyle(MyTactTheme.ColorToken.secondary)
                            } header: {
                                Text(selectedSlot?.label ?? "手入力")
                            }
                        }
                        ForEach(currentClasses) { lesson in
                            Section {
                                VStack(alignment: .leading, spacing: 7) {
                                    Text(lesson.name).font(.subheadline.weight(.semibold))
                                    accentPicker(for: lesson)
                                    ForEach(visibleSlots(of: lesson), id: \.self) { slot in
                                        HStack {
                                            Text(slot.label).font(.caption).foregroundStyle(MyTactTheme.ColorToken.secondary)
                                            TextField("教室（例：工232）", text: room(for: lesson.id, slot: slot))
                                                .accessibilityLabel("\(lesson.name) \(slot.label)の教室")
                                        }
                                    }
                                }
                            } header: {
                                if lesson.id == currentClasses.first?.id { Text(selectedSlot?.label ?? "手入力") }
                            }
                            // The map link gets its own card under the course card.
                            let typed = typedRooms(of: lesson)
                            if !typed.isEmpty {
                                Section {
                                    ForEach(typed, id: \.self) { buildingRow(for: $0) }
                                }
                            }
                        }
                    }
                }
                .myTactRows()
            }
            .myTactScreen()
            .navigationTitle("教室の登録")
            .navigationBarTitleDisplayMode(.inline)
            .navigationDestination(item: $mapRoom) { CampusLocationView(room: $0) }
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("閉じる") { dismiss() }
                        .myTactToolbarConfirm()
                }
            }
            // Edits save as they happen; there is no separate 保存 step.
            .onChange(of: rooms) { persist() }
            .onChange(of: accents) { persist() }
            .onDisappear {
                WidgetCenter.shared.reloadTimelines(ofKind: "TACTAssignments")
                onSaved()
            }
            .task(id: photo) {
                if let photo { await read(photo) }
            }
        }
    }

    private func visibleSlots(of lesson: TimetableClass) -> [TimetableSlot] {
        lesson.slots.filter { selectedSlot == nil || $0 == selectedSlot }
    }

    /// The lesson's typed rooms in slot order, each once (a double period usually repeats the same room).
    private func typedRooms(of lesson: TimetableClass) -> [String] {
        var seen = Set<String>()
        return visibleSlots(of: lesson)
            .compactMap { TimetableRooms.room(in: rooms, courseID: lesson.id, slot: $0)?.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty && seen.insert($0).inserted }
    }

    /// The typed room's building and a link to its map; unknown rooms say so instead of guessing.
    @ViewBuilder
    private func buildingRow(for room: String) -> some View {
        if let building = Campus.bundled.building(forRoom: room) {
            Button { mapRoom = room } label: {
                HStack(spacing: MyTactTheme.Space.medium) {
                    Image(systemName: "mappin.and.ellipse")
                        .font(.body.weight(.semibold))
                        .foregroundStyle(MyTactTheme.ColorToken.action)
                        .frame(width: 36, height: 36)
                        .background(MyTactTheme.ColorToken.selected, in: Circle())
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(building.name)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(MyTactTheme.ColorToken.text)
                        Text("教室 \(room)")
                            .font(.caption)
                            .foregroundStyle(MyTactTheme.ColorToken.secondary)
                    }
                    Spacer(minLength: MyTactTheme.Space.small)
                    Text("地図で見る")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(MyTactTheme.ColorToken.action)
                    Image(systemName: "chevron.right")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(MyTactTheme.ColorToken.action)
                        .accessibilityHidden(true)
                }
                .frame(minHeight: 44)
            }
        } else {
            Label("教室 \(room)：位置情報が未登録です", systemImage: "mappin.slash")
                .font(.subheadline)
                .foregroundStyle(MyTactTheme.ColorToken.secondary)
                .frame(minHeight: 44, alignment: .leading)
        }
    }

    /// Course color swatches; blue is the default and clears the stored choice.
    private func accentPicker(for lesson: TimetableClass) -> some View {
        let selected = CourseAccents.accent(for: lesson.id, in: accents) ?? .blue
        return HStack(spacing: 10) {
            Text("色").font(.caption).foregroundStyle(MyTactTheme.ColorToken.secondary)
            ForEach(CourseAccent.allCases) { accent in
                Button {
                    accents[lesson.id] = accent == .blue ? nil : accent.rawValue
                } label: {
                    Circle()
                        .fill(accent.color)
                        .frame(width: 24, height: 24)
                        .overlay {
                            if accent == selected {
                                Image(systemName: "checkmark")
                                    .font(.caption2.weight(.bold))
                                    .foregroundStyle(MyTactTheme.ColorToken.onAction)
                            }
                        }
                        .padding(4)
                        .overlay(Circle().strokeBorder(accent == selected ? accent.color : .clear, lineWidth: 2))
                        .frame(minWidth: 32, minHeight: 32)
                        .contentShape(Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("\(lesson.name)の色：\(accent.label)")
                .accessibilityAddTraits(accent == selected ? .isSelected : [])
            }
        }
    }

    private var importSection: some View {
        Section {
            PhotosPicker(selection: $photo, matching: .images) {
                Label("すごい時間割のスクリーンショットを選ぶ", systemImage: "photo")
            }
            .disabled(reading || currentClasses.isEmpty)
            if reading { ProgressView("スクリーンショットを読み取り中") }
            if let errorMessage {
                Text(errorMessage).font(.footnote).foregroundStyle(MyTactTheme.ColorToken.urgent)
            }
        } footer: {
            Text("月〜金・1〜5限の表全体が入った画像を選んでください。読み取りは端末内で行います。")
        }
    }

    private struct Suggestion: Identifiable {
        let slot: TimetableSlot
        let matches: [TimetableClass]
        var selectedCourse: String?
        var room: String

        var id: TimetableSlot { slot }
        var canSave: Bool { selectedCourse != nil && !room.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
    }

    private func suggestionRow(_ suggestion: Binding<Suggestion>) -> some View {
        let value = suggestion.wrappedValue
        return VStack(alignment: .leading, spacing: 5) {
            Text(value.slot.label).font(.caption).foregroundStyle(MyTactTheme.ColorToken.secondary)
            if value.matches.count > 1 {
                Picker("TACTの授業", selection: suggestion.selectedCourse) {
                    Text("保存しない").tag(nil as String?)
                    ForEach(value.matches) { Text($0.name).tag(Optional($0.id)) }
                }
            } else if let match = value.matches.first {
                Text(match.name).font(.subheadline.weight(.semibold))
                Toggle("このコマを登録", isOn: Binding {
                    suggestion.wrappedValue.selectedCourse != nil
                } set: { enabled in
                    suggestion.wrappedValue.selectedCourse = enabled ? match.id : nil
                })
                .font(.caption)
            } else {
                Text("照合先なし").font(.caption).foregroundStyle(MyTactTheme.ColorToken.secondary)
            }
            TextField("読み取った教室", text: suggestion.room)
                .disabled(value.matches.isEmpty)
        }
    }

    @MainActor
    private func read(_ photo: PhotosPickerItem) async {
        reading = true
        errorMessage = nil
        importDetails = nil
        suggestions = []
        defer { if !Task.isCancelled { reading = false } }
        do {
            guard let data = try await photo.loadTransferable(type: Data.self) else {
                throw TimetableScreenshotReader.ReadError.image
            }
            let parsed = try await Task.detached(priority: .userInitiated) {
                try TimetableScreenshotReader.read(data)
            }.value
            try Task.checkCancellation()
            let refined = await TimetableScreenshotReader.refine(parsed)
            try Task.checkCancellation()
            suggestions = refined.rooms.map { cell in
                let matches = currentClasses.filter { $0.slots.contains(cell.slot) }
                return Suggestion(slot: cell.slot, matches: matches,
                                  selectedCourse: matches.count == 1 && !isDifferentAcademicYear(refined) ? matches.first?.id : nil,
                                  room: cell.room)
            }
            importDetails = refined
        } catch is CancellationError {
            return
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func isDifferentAcademicYear(_ screenshot: TimetableScreenshot) -> Bool {
        guard let label = screenshot.termLabel, let year = Int(label.prefix(4)) else { return false }
        return year != term.year
    }

    private func room(for id: String, slot: TimetableSlot) -> Binding<String> {
        Binding { TimetableRooms.room(in: rooms, courseID: id, slot: slot) ?? "" } set: { value in
            let lesson = currentClasses.first { $0.id == id }
            if let previous = rooms.removeValue(forKey: id), let lesson {
                for scheduled in lesson.slots {
                    let key = TimetableRooms.key(for: id, slot: scheduled)
                    if rooms[key] == nil { rooms[key] = previous }
                }
            }
            // A double or triple period (e.g. 金2–3) is one class in one room, so typing it once fills the
            // touching periods of that day too. Other days keep their own rooms.
            let periods = Set((lesson?.slots ?? []).filter { $0.weekday == slot.weekday }.map(\.period))
            var first = slot.period, last = slot.period
            while periods.contains(first - 1) { first -= 1 }
            while periods.contains(last + 1) { last += 1 }
            for period in first...last {
                rooms[TimetableRooms.key(for: id, slot: TimetableSlot(weekday: slot.weekday, period: period))] = value
            }
        }
    }

    /// Moves the checked screenshot rooms into the manual list, which saves them.
    private func applySuggestions() {
        for suggestion in suggestions where suggestion.canSave {
            guard let course = suggestion.selectedCourse else { continue }
            rooms[TimetableRooms.key(for: course, slot: suggestion.slot)] = suggestion.room
        }
        suggestions = []
        importDetails = nil
        photo = nil
    }

    private func persist() {
        do {
            try TimetableRooms.save(rooms)
            try CourseAccents.save(accents)
        } catch {
            errorMessage = "教室を保存できませんでした。"
        }
    }
}
