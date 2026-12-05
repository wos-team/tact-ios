// Documentation only. All titles, deadlines, summaries and schedules are fictional.
// No network requests, sign-in, Keychain access or account-store reads are performed.
import SwiftUI
import AppKit

let previewDate = AcademicDay.calendar.date(from: DateComponents(year: 2026, month: 12, day: 7, hour: 10))!
private let sampleTitles = ["演習レポート", "第3回 確認テスト", "データ分析課題"]
private let sampleCourses = ["プログラミング入門", "統計学", "情報科学"]
private let sampleSummaries = ["演習問題1〜3を解き、PDF形式で提出。", "授業内容を復習して解答。", "データを集計し、結果をレポートにまとめる。"]

private var assignments: [Assignment] {
    (0..<3).map { i in
        let due = previewDate.addingTimeInterval(Double([7200, 50400, 136800][i]))
        return Assignment(id: "sample-task-\(i)", title: sampleTitles[i], course: sampleCourses[i], due: due,
                          closes: due, submitted: false, courseID: "sample-course-\(i)", isQuiz: i == 1)
    }
}

private var lessons: [TimetableClass] {
    let names = ["プログラミング入門", "統計学", "情報科学", "英語", "線形代数", "日本経済"]
    let days = ["月1", "月2", "水3", "火2", "木1", "金4"]
    return names.indices.compactMap { i in
        TimetableClass(site: .init(id: "sample-course-\(i)", title: "\(names[i])（2026年度 秋学期 II / \(days[i])）",
                                  type: nil, shortDescription: nil, sitePages: nil))
    }
}
private let accents = ["sample-course-0": "blue", "sample-course-1": "teal", "sample-course-2": "purple"]
private var rooms: [String: String] {
    Dictionary(uniqueKeysWithValues: lessons.enumerated().flatMap { i, lesson in
        lesson.slots.map { (TimetableRooms.key(for: lesson.id, slot: $0), ["IB015", "全学A21", "工232", "全学B12", "全学A31", "全学C11"][i]) }
    })
}

private struct PreviewPanel<Content: View>: View {
    let title: String
    @ViewBuilder let content: () -> Content
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("UI PREVIEW · FICTIONAL DATA").font(.system(size: 10, weight: .semibold)).tracking(1)
                .foregroundStyle(MyTactTheme.ColorToken.secondary)
            Text(title).font(.title.bold()).foregroundStyle(MyTactTheme.ColorToken.text)
            content()
        }
        .padding(20)
        .frame(width: 404, alignment: .leading)
        .background(MyTactTheme.ColorToken.canvas)
        .tint(MyTactTheme.ColorToken.action)
        .environment(\.locale, Locale(identifier: "ja_JP"))
    }
}

private struct AssignmentPreview: View {
    var body: some View {
        PreviewPanel(title: "課題") {
            MyTactWordmark().frame(width: 146, height: 32)
            MyTactPendingCount(count: assignments.count)
            VStack(spacing: 0) {
                ForEach(Array(assignments.enumerated()), id: \.element.id) { i, item in
                    MyTactAssignmentCard(title: item.title, course: item.course,
                        deadline: i == 0 ? "12/7(月) 12:00" : i == 1 ? "12/8(火) 00:00" : "12/9(水) 00:00",
                        status: i == 0 ? "3時間以内" : "未提出", tone: i == 0 ? .urgent : .neutral,
                        isQuiz: item.isQuiz == true, accent: nil, open: {}) {
                            if i == 0 {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text("要約").font(.caption.weight(.semibold))
                                    Text(sampleSummaries[i]).font(.subheadline)
                                }
                                .foregroundStyle(MyTactTheme.ColorToken.secondary)
                                .padding(.leading, 10)
                                .overlay(alignment: .leading) { Rectangle().fill(MyTactTheme.ColorToken.border).frame(width: 2) }
                            }
                        }
                }
            }
            MyTactSyncStatus(state: .ready, lastSynced: "12/7 10:00")
        }
    }
}

private struct WidgetPreview: View {
    private var entry: AssignmentEntry {
        let snapshot = Snapshot(sessionID: UUID(uuidString: "00000000-0000-0000-0000-000000000001")!,
                                syncedAt: previewDate, assignments: assignments, timetable: lessons)
        var summaries: [String: AssignmentSummaryPreview] = [:]
        for (i, item) in assignments.enumerated() where item.isQuiz != true {
            summaries[item.id] = AssignmentSummaryPreview(checkedAt: previewDate, text: sampleSummaries[i], includesAllPDFs: true)
        }
        return AssignmentEntry(date: previewDate, snapshot: snapshot, status: .ready,
                               rooms: rooms, accents: accents, summaries: summaries)
    }
    var body: some View {
        PreviewPanel(title: "ウィジェット") {
            Text("大サイズ · 課題の要約と今日の時間割").font(.subheadline).foregroundStyle(MyTactTheme.ColorToken.secondary)
            WidgetCard(entry: entry, compact: false, large: true)
                .frame(width: 364, height: 382)
                .background(MyTactTheme.ColorToken.surface, in: RoundedRectangle(cornerRadius: 22))
            Text("端末内で生成した要約を表示します。").font(.footnote).foregroundStyle(MyTactTheme.ColorToken.secondary)
        }
    }
}

@main struct DocumentationRenderer {
    @MainActor static func main() throws {
        let output = URL(fileURLWithPath: CommandLine.arguments[1])
        func render<V: View>(_ view: V, name: String) throws {
            let renderer = ImageRenderer(content: view.background(MyTactTheme.ColorToken.canvas).environment(\.colorScheme, .light))
            renderer.scale = 2
            guard let bitmap = renderer.cgImage,
                  let png = NSBitmapImageRep(cgImage: bitmap).representation(using: .png, properties: [:]) else {
                fatalError("Could not render \(name)")
            }
            try png.write(to: output.appendingPathComponent(name))
            print("Rendered \(name)")
        }
        try render(AssignmentPreview(), name: "assignments.png")
        try render(PreviewPanel(title: "時間割") {
            Text("2026年度 秋学期 II").font(.subheadline).foregroundStyle(MyTactTheme.ColorToken.secondary)
            DocumentationTimetable(classes: lessons, rooms: rooms, accents: accents)
            Text("授業をタップして、教室と色を登録。").font(.footnote).foregroundStyle(MyTactTheme.ColorToken.secondary)
        }, name: "timetable.png")
        try render(WidgetPreview(), name: "widget.png")
    }
}
