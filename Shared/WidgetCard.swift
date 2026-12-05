import SwiftUI
import WidgetKit

/// Widget text size chosen in the app's ウィジェット settings; stored in the app group so the widget reads it.
enum WidgetTextSize: String, CaseIterable, Identifiable {
    case small, standard, large

    static let key = "widgetTextSize"
    static var saved: WidgetTextSize {
        UserDefaults(suiteName: TACTStore.group)?.string(forKey: key).flatMap(WidgetTextSize.init) ?? .standard
    }

    var id: String { rawValue }
    var label: String {
        switch self {
        case .small: "小"
        case .standard: "標準"
        case .large: "大"
        }
    }
    var scale: CGFloat {
        switch self {
        case .small: 0.9
        case .standard: 1
        case .large: 1.12
        }
    }
}

extension EnvironmentValues {
    @Entry var widgetTextScale: CGFloat = 1
}

let urgentDeadlineInterval: TimeInterval = 3 * 60 * 60

struct AssignmentEntry: TimelineEntry {
    var date: Date
    let snapshot: Snapshot?
    let status: SyncStatus
    var lastAttemptAt: Date? = nil
    var rooms: [String: String] = [:]
    var accents: [String: String] = CourseAccents.values
    var summaries: [String: AssignmentSummaryPreview] = [:]
    var timetableDate: Date? = nil
    var assignments: [Assignment] { snapshot?.upcoming(at: date) ?? [] }
}


enum SyncStatus {
    case signedOut
    case ready
    case syncing
    case reconnect
    case delayed
}

/// Signal kit colors on a neutral surface. Quizzes are told apart by their 小テスト label, not color.
/// Courses use their accent from the room editor, else the kit action color.
private enum WidgetPalette {
    static func urgent(_ scheme: ColorScheme) -> Color { MyTactTheme.ColorToken.urgent }
}

struct WidgetCard: View {
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.widgetTextScale) private var scale
    let entry: AssignmentEntry
    let compact: Bool
    var large = false
    var extraLarge = false
    var tall = false

    private var displayCalendar: Calendar {
        var calendar = Calendar.current
        calendar.locale = Locale(identifier: "ja_JP")
        return calendar
    }

    var body: some View {
        Group {
            if large || extraLarge || tall {
                summaryCard
            } else {
                standardCard
            }
        }
        // Relative times ("あと12時間", "2時間前") follow this locale, so pin it to Japanese like the rest of the widget.
        .environment(\.locale, Locale(identifier: "ja_JP"))
    }

    private var standardCard: some View {
        VStack(alignment: .leading, spacing: compact ? 5 : 2) {
            if let first = entry.assignments.first {
                if compact {
                    nextAssignment(first)
                } else {
                    assignmentList(Array(entry.assignments.prefix(3)))
                }
            } else {
                Text(emptyMessage)
                    .font(.system(size: (14) * scale, weight: .medium))
                    .frame(maxHeight: compact ? .infinity : nil, alignment: .center)
            }
            if !compact {
                Spacer(minLength: 0)
                Divider()
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 8) {
                        Label("\(AcademicDay(on: entry.timetableDate ?? entry.date).weekdayLabel)曜の時間割", systemImage: "calendar")
                            .font(.system(size: (9) * scale, weight: .semibold))
                            .foregroundStyle(.secondary)
                            .fixedSize()
                            .accessibilityAddTraits(.isHeader)
                        Spacer(minLength: 0)
                        if let snapshot = entry.snapshot {
                            syncStatus(snapshot, trailing: true)
                        }
                    }
                    TimetableWidget(timetable: entry.snapshot?.timetable, rooms: entry.rooms, accents: entry.accents, date: entry.timetableDate ?? entry.date)
                }
                .layoutPriority(1)
            } else if let snapshot = entry.snapshot {
                Spacer(minLength: 0)
                Divider()
                syncStatus(snapshot)
                    .layoutPriority(1)
            }
        }
        .padding(.horizontal, compact ? 14 : 16)
        .padding(.top, compact ? 14 : 8)
        .padding(.bottom, compact ? 11 : 6)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private var summaryCard: some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                Label("締切の近い課題", systemImage: "checklist")
                    .font(.system(size: (16) * scale, weight: .semibold))
                    .foregroundStyle(MyTactTheme.ColorToken.action)
                    .accessibilityAddTraits(.isHeader)
                    .fixedSize()
                Spacer(minLength: 0)
                if let snapshot = entry.snapshot { syncStatus(snapshot, trailing: true) }
            }
            Divider()

            if entry.assignments.isEmpty {
                VStack(spacing: 8) {
                    Image(systemName: entry.snapshot == nil ? "arrow.trianglehead.clockwise" : "tray")
                        .font(.title2)
                        .foregroundStyle(MyTactTheme.ColorToken.action)
                        .accessibilityHidden(true)
                    Text(emptyMessage)
                        .font(.subheadline.weight(.medium))
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
            } else {
                let assignments = Array(entry.assignments.prefix(extraLarge ? 6 : tall ? 4 : 3))
                if extraLarge && assignments.count > 1 {
                    let columnCount = (assignments.count + 1) / 2
                    HStack(alignment: .top, spacing: 14) {
                        summaryRows(Array(assignments.prefix(columnCount)), lineLimit: 1)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        Rectangle()
                            .fill(.secondary.opacity(0.25))
                            .frame(width: 1)
                            .accessibilityHidden(true)
                        summaryRows(Array(assignments.dropFirst(columnCount)), lineLimit: 1)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                } else {
                    summaryRows(assignments, lineLimit: assignments.count >= 3 ? 1 : assignments.count == 2 ? 1 : 3)
                }
                Spacer(minLength: 0)
            }

            Divider()
            VStack(alignment: .leading, spacing: 5) {
                Label("\(AcademicDay(on: entry.timetableDate ?? entry.date).weekdayLabel)曜の時間割", systemImage: "calendar")
                    .font(.system(size: (13) * scale, weight: .semibold))
                    .foregroundStyle(MyTactTheme.ColorToken.action)
                    .accessibilityAddTraits(.isHeader)
                TimetableWidget(timetable: entry.snapshot?.timetable, rooms: entry.rooms, accents: entry.accents, date: entry.timetableDate ?? entry.date, expanded: true)
            }
            .fixedSize(horizontal: false, vertical: true)
            .layoutPriority(1)
        }
        .padding(16)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private func summaryRows(_ assignments: [Assignment], lineLimit: Int? = nil) -> some View {
        let lines = lineLimit ?? (assignments.count == 1 ? 8 : assignments.count == 2 ? 4 : 2)
        return VStack(alignment: .leading, spacing: 6) {
            ForEach(assignments) { assignment in
                summaryRow(assignment, lines: lines)
            }
        }
    }

    private func summaryRow(_ assignment: Assignment, lines: Int) -> some View {
        let preview = entry.summaries[assignment.id]
        let tint = tint(assignment)
        return VStack(alignment: .leading, spacing: 3) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(assignment.displayCourse)
                    .font(.system(size: (12) * scale, weight: .medium))
                    .foregroundStyle(tint)
                    .lineLimit(1)
                Spacer(minLength: 0)
                deadline(assignment)
                    .font(.system(size: (12) * scale, weight: .semibold))
                    .lineLimit(1)
                    .monospacedDigit()
                    .fixedSize()
            }
            Text(title(assignment))
                .font(.system(size: (15) * scale, weight: .semibold))
                .lineLimit(1)
            if let summary = preview?.text {
                Text((preview?.includesAllPDFs == false ? "一部PDF未反映 · " : "") + summary.split(whereSeparator: \.isNewline).joined(separator: " "))
                    .font(.system(size: (13) * scale))
                    .foregroundStyle(.secondary)
                    .lineLimit(lines)
                    .privacySensitive()
            } else if let excerpt = preview?.originalExcerpt {
                Text("指示文 · " + excerpt.split(whereSeparator: \.isNewline).joined(separator: " "))
                    .font(.system(size: (13) * scale))
                    .foregroundStyle(.secondary)
                    .lineLimit(lines)
                    .privacySensitive()
            } else if assignment.isQuiz != true {
                Text("内容はアプリで確認")
                    .font(.system(size: (12) * scale))
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.horizontal, 9)
        .padding(.vertical, large ? 2 : 4)
        .background(tint.opacity(colorScheme == .dark ? 0.11 : 0.07), in: RoundedRectangle(cornerRadius: 7))
        .overlay(alignment: .leading) {
            Capsule().fill(tint).frame(width: 2).padding(.vertical, 6).accessibilityHidden(true)
        }
        .foregroundStyle(.primary)
        .accessibilityElement(children: .combine)
    }

    private func nextAssignment(_ assignment: Assignment) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 4) {
                Text(assignment.displayCourse)
                    .font(.system(size: (12) * scale, weight: .medium))
                    .foregroundStyle(tint(assignment))
                    .lineLimit(2)
                Text(title(assignment))
                    .font(.system(size: (17) * scale, weight: .semibold))
                    .lineLimit(2)
            }
            Spacer(minLength: 5)
            deadline(assignment)
                .font(.system(size: (16) * scale, weight: .semibold))
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.80)
                .frame(maxWidth: .infinity, alignment: .leading)
                .multilineTextAlignment(.leading)
        }
        .accessibilityElement(children: .combine)
    }

    private func assignmentList(_ assignments: [Assignment]) -> some View {
        VStack(spacing: 0) {
            ForEach(assignments) { assignment in
                if assignment.id != assignments.first?.id {
                    Divider()
                }
                GeometryReader { geometry in
                    let spacing: CGFloat = 6
                    let columnWidth = max(0, (geometry.size.width - 2 * spacing) / 3)

                    HStack(spacing: spacing) {
                        Text(assignment.displayCourse)
                            .font(.system(size: (12) * scale, weight: .medium))
                            .foregroundStyle(.secondary)
                            .minimumScaleFactor(0.84)
                            .frame(width: columnWidth, alignment: .leading)

                        Text(title(assignment))
                            .font(.system(size: (14) * scale, weight: .semibold))
                            .foregroundStyle(tint(assignment))
                            .minimumScaleFactor(0.86)
                            .frame(width: columnWidth, alignment: .leading)

                        deadline(assignment)
                            .font(.system(size: (13) * scale, weight: .medium))
                            .monospacedDigit()
                            .minimumScaleFactor(0.82)
                            .multilineTextAlignment(.trailing)
                            .frame(width: columnWidth, alignment: .trailing)
                    }
                    .lineLimit(1)
                    .frame(height: geometry.size.height)
                }
                .frame(height: 24)
                .accessibilityElement(children: .combine)
            }
        }
    }

    private func deadline(_ assignment: Assignment) -> Text {
        guard assignment.hasDeadline else { return Text("締切なし").foregroundColor(.secondary) }
        let remaining = assignment.due.timeIntervalSince(entry.date)
        let color = remaining <= urgentDeadlineInterval ? WidgetPalette.urgent(colorScheme)
            : tint(assignment)
        if remaining <= 0 { return Text("締切超過").foregroundColor(color) }
        if remaining < 60 { return Text("あと1分未満").foregroundColor(color) }

        if #available(iOS 18.0, macOS 15.0, *), !large, !extraLarge, !tall {
            let format = SystemFormatStyle.DateOffset(
                to: assignment.due, allowedFields: [.day, .hour, .minute], maxFieldCount: 2, sign: .never
            ).calendar(displayCalendar)
            return Text("あと\(TimeDataSource<Date>.currentDate, format: format)").foregroundColor(color)
        }
        return Text("あと\(durationText(remaining))").foregroundColor(color)
    }

    private var emptyMessage: String {
        switch entry.status {
        case .signedOut: "アプリでTACTに接続"
        case .reconnect: "アプリでTACTに再接続"
        case .delayed: "更新できませんでした"
        case .syncing: "課題・小テストを同期中"
        case .ready:
            if let snapshot = entry.snapshot {
                (snapshot.failedCourseCount ?? 0) > 0 ? "一部の講義を取得できません" : "未提出の課題・小テストはありません"
            } else {
                "課題・小テストを取得中"
            }
        }
    }

    private func syncStatus(_ snapshot: Snapshot, trailing: Bool = false) -> some View {
        let label: String
        switch entry.status {
        case .reconnect: label = "要再接続"
        case .delayed: label = "同期失敗・前回"
        case .syncing: label = "同期中・前回"
        case .ready, .signedOut: label = (snapshot.failedCourseCount ?? 0) > 0 ? "一部同期" : "同期"
        }
        let elapsed: Text
        if #available(iOS 18.0, macOS 15.0, *), !large, !extraLarge, !tall {
            let format = SystemFormatStyle.DateReference(
                to: snapshot.syncedAt, allowedFields: [.minute, .hour, .day], thresholdField: .day
            ).calendar(displayCalendar)
            elapsed = Text(.currentDate, format: format)
        } else {
            let age = entry.date.timeIntervalSince(snapshot.syncedAt)
            elapsed = age < 60 ? Text("たった今") : Text("\(durationText(age))前")
        }

        return Text("\(label) \(elapsed)")
            .font(.system(size: (10) * scale))
            .foregroundStyle(.secondary)
            .monospacedDigit()
            .lineLimit(1)
            .minimumScaleFactor(0.85)
            .frame(maxWidth: .infinity, alignment: trailing ? .trailing : .leading)
            .multilineTextAlignment(trailing ? .trailing : .leading)
    }

    private func durationText(_ duration: TimeInterval) -> String {
        let minutes = Int(max(0, duration) / 60)
        let hours = minutes / 60
        let days = hours / 24
        if days > 0 { return "\(days)日\(hours % 24)時間" }
        if hours > 0 { return "\(hours)時間\(minutes % 60)分" }
        return "\(minutes)分"
    }

    private func tint(_ assignment: Assignment) -> Color {
        CourseAccents.accent(for: assignment.courseID, in: entry.accents)?.color ?? MyTactTheme.ColorToken.action
    }

    private func title(_ assignment: Assignment) -> String {
        assignment.isQuiz == true ? "小テスト · \(assignment.title)" : assignment.title
    }


}

