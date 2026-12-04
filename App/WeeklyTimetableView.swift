import SwiftUI

struct WeeklyTimetableView: View {
    @State private var term = TimetableTerm.current()
    @State private var showsTerms = false

    let classes: [TimetableClass]?
    let rooms: [String: String]
    var accents: [String: String] = [:]
    let edit: (TimetableTerm, TimetableSlot?) -> Void

    private let weekdays = Array(2...6)
    @ScaledMetric(relativeTo: .subheadline) private var rowHeight: CGFloat = 94

    private var years: [Int] {
        Set((classes ?? []).map(\.year) + [TimetableTerm.current().year]).sorted(by: >)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                let lessons = (classes ?? []).filter(term.includes)
                let lastPeriod = lessons.flatMap(\.slots).map(\.period).max() ?? 5
                let periods = Array(1...max(5, lastPeriod))
                var bySlot: [TimetableSlot: [TimetableClass]] {
                    var result: [TimetableSlot: [TimetableClass]] = [:]
                    for lesson in lessons {
                        for slot in lesson.slots { result[slot, default: []].append(lesson) }
                    }
                    return result
                }
                VStack(alignment: .leading, spacing: 14) {
                    HStack {
                        Text("\(String(term.year))年度 \(term.label)")
                            .font(.subheadline)
                            .foregroundStyle(MyTactTheme.ColorToken.secondary)
                        Spacer()
                        Button("学期切替") { showsTerms = true }
                            .font(.subheadline.weight(.semibold))
                    }
                    grid(periods: periods, bySlot: bySlot)
                    if lessons.isEmpty {
                        Text(classes == nil ? "TACTと同期すると時間割が表示されます。" : "この学期の曜日・時限を取得できる授業はありません。")
                            .font(.footnote)
                            .foregroundStyle(MyTactTheme.ColorToken.secondary)
                    } else {
                        Button {
                            edit(term, nil)
                        } label: {
                            Label("教室の登録・スクショ取り込み", systemImage: "square.and.pencil")
                                .font(.subheadline.weight(.medium))
                        }
                        .buttonStyle(MyTactPrimaryButtonStyle())
                    }
                }
                .padding(.horizontal, MyTactTheme.Space.page)
                .padding(.vertical, MyTactTheme.Space.medium)
            }
            .background(MyTactTheme.ColorToken.canvas)
            .navigationTitle("時間割")
        }
        .sheet(isPresented: $showsTerms) { termPicker }
    }

    private var termPicker: some View {
        NavigationStack {
            List {
                Picker("年度", selection: Binding {
                    term.year
                } set: { year in
                    term = TimetableTerm(year: year, index: term.index)
                }) {
                    ForEach(years, id: \.self) { Text(verbatim: "\($0)年度").tag($0) }
                }
                Section("学期") {
                    ForEach(1...4, id: \.self) { index in
                        let candidate = TimetableTerm(year: term.year, index: index)
                        Button {
                            term = candidate
                            showsTerms = false
                        } label: {
                            HStack {
                                Text(candidate.label)
                                Spacer()
                                if term == candidate { Image(systemName: "checkmark").accessibilityHidden(true) }
                            }
                        }
                        .accessibilityAddTraits(term == candidate ? .isSelected : [])
                    }
                }
                .myTactRows()
            }
            .myTactScreen()
            .navigationTitle("学期切替")
            .navigationBarTitleDisplayMode(.inline)
        }
        .presentationDetents([.medium, .large])
    }

    private func grid(periods: [Int], bySlot: [TimetableSlot: [TimetableClass]]) -> some View {
        GeometryReader { geometry in
            let railWidth: CGFloat = 32
            let columnWidth = max(0, (geometry.size.width - railWidth) / 5)
            let today = AcademicDay(on: .now).weekday
            let isCurrentTerm = term == .current()
            let activePeriod = isCurrentTerm ? TimetableDay(classes: classes ?? [], at: .now).activePeriod : nil

            VStack(spacing: 0) {
                HStack(spacing: 0) {
                    Color.clear.frame(width: railWidth, height: 30)
                    ForEach(weekdays, id: \.self) { day in
                        let isToday = isCurrentTerm && day == today
                        Text(TimetableSlot(weekday: day, period: 1).label.prefix(1))
                            .font(.subheadline.weight(isToday ? .bold : .medium))
                            .foregroundStyle(isToday ? MyTactTheme.ColorToken.action : MyTactTheme.ColorToken.secondary)
                            .frame(width: columnWidth, height: 30)
                            .accessibilityLabel(isToday ? "\(TimetableSlot(weekday: day, period: 1).label.prefix(1))曜、今日" : "\(TimetableSlot(weekday: day, period: 1).label.prefix(1))曜")
                            .accessibilityAddTraits(isToday ? .isSelected : [])
                    }
                }

                ForEach(periods, id: \.self) { period in
                    HStack(spacing: 0) {
                        periodLabel(period)
                            .frame(width: railWidth, height: rowHeight, alignment: .top)
                        ForEach(weekdays, id: \.self) { day in
                            let slot = TimetableSlot(weekday: day, period: period)
                            lessonCell(bySlot[slot, default: []], slot: slot,
                                       isNow: day == today && period == activePeriod)
                                .frame(width: max(0, columnWidth - 4), height: max(0, rowHeight - 4))
                                .frame(width: columnWidth, height: rowHeight)
                        }
                    }
                }
            }
        }
        .frame(height: 30 + CGFloat(periods.count) * rowHeight)
    }

    @ViewBuilder
    private func lessonCell(_ lessons: [TimetableClass], slot: TimetableSlot, isNow: Bool) -> some View {
        let shape = RoundedRectangle(cornerRadius: 10)
        if let first = lessons.first {
            let room = TimetableRooms.room(in: rooms, courseID: first.id, slot: slot)
            let accent = CourseAccents.accent(for: first.id, in: accents)?.color
            Button {
                edit(term, slot)
            } label: {
                VStack(alignment: .leading, spacing: 4) {
                    Text(first.name)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(isNow ? MyTactTheme.ColorToken.onAction : MyTactTheme.ColorToken.text)
                        .lineLimit(4)
                        .layoutPriority(1)
                    Text(room ?? "教室未登録")
                        .font(.caption2)
                        .foregroundStyle(isNow ? MyTactTheme.ColorToken.onAction : MyTactTheme.ColorToken.secondary)
                        .lineLimit(1)
                    if lessons.count > 1 {
                        Text("ほか\(lessons.count - 1)件")
                            .font(.caption2)
                            .foregroundStyle(isNow ? MyTactTheme.ColorToken.onAction : MyTactTheme.ColorToken.secondary)
                    }
                }
                .multilineTextAlignment(.leading)
                .padding(5)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                .background(isNow ? accent ?? MyTactTheme.ColorToken.action
                            : accent?.opacity(0.18) ?? MyTactTheme.ColorToken.selected, in: shape)
                .overlay(alignment: .leading) {
                    if let accent, !isNow {
                        Capsule().fill(accent).frame(width: 3).padding(.vertical, 6).accessibilityHidden(true)
                    }
                }
                .contentShape(shape)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("\(slot.label)、\(first.name)、教室\(room ?? "未登録")\(isNow ? "、授業中" : "")")
            .accessibilityHint("教室と色を編集")
        } else {
            shape.fill(MyTactTheme.ColorToken.surfaceAlt).accessibilityHidden(true)
        }
    }

    private func periodLabel(_ period: Int) -> some View {
        VStack(spacing: 4) {
            Text("\(period)").font(.headline)
            if TimetablePeriod.standard.indices.contains(period - 1) {
                let time = TimetablePeriod.standard[period - 1]
                VStack(spacing: 1) {
                    Text(TimetablePeriod.clock(time.lowerBound))
                    Text(TimetablePeriod.clock(time.upperBound))
                }
                .font(.system(size: 8).monospacedDigit())
            }
        }
        .foregroundStyle(MyTactTheme.ColorToken.secondary)
        .accessibilityLabel("\(period)限")
    }

}
