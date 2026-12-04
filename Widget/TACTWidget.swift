import SwiftUI
import WidgetKit

private extension WidgetFamily {
    var isExtraLargePortrait: Bool {
        if #available(iOS 27.0, *) { return self == .systemExtraLargePortrait }
        return false
    }

    var showsSummaries: Bool {
        self == .systemLarge || self == .systemExtraLarge || isExtraLargePortrait
    }
}

struct AssignmentProvider: TimelineProvider {
    func placeholder(in context: Context) -> AssignmentEntry {
        let now = Date()
        let examples = [
            Assignment(id: "example-1", title: "第6回 演習課題", course: "知能システム制御",
                       due: now.addingTimeInterval(2 * 3600), closes: now.addingTimeInterval(2 * 3600), submitted: false),
            Assignment(id: "example-2", title: "第7回 確認テスト", course: "オペレーティング・システム",
                       due: now.addingTimeInterval(36 * 3600), closes: now.addingTimeInterval(36 * 3600), submitted: false, isQuiz: true),
            Assignment(id: "example-3", title: "構文解析レポート", course: "コンパイラ",
                       due: now.addingTimeInterval(52 * 3600), closes: now.addingTimeInterval(52 * 3600), submitted: false)
        ]
        let snapshot = Snapshot(sessionID: UUID(), syncedAt: now, assignments: examples)
        let summaries = [
            "example-1": AssignmentSummaryPreview(text: "指定の係数で応答を計算し、グラフと考察を1つのPDFにまとめて提出する。", includesAllPDFs: true),
            "example-3": AssignmentSummaryPreview(text: "配布された文法に従って構文木を描き、導出手順をレポートに記載する。", includesAllPDFs: true)
        ]
        return AssignmentEntry(date: now, snapshot: snapshot, status: .ready, summaries: summaries)
    }

    func getSnapshot(in context: Context, completion: @escaping (AssignmentEntry) -> Void) {
        if context.isPreview {
            completion(placeholder(in: context))
            return
        }
        var entry = cachedEntry()
        loadSummaries(into: &entry, for: context.family)
        completion(entry)
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<AssignmentEntry>) -> Void) {
        if context.family.isExtraLargePortrait {
            completion(makeTimeline(from: cachedEntry(), family: context.family))
            Task { @MainActor in _ = await WidgetBackgroundSync.shared.entry() }
            return
        }
        Task { @MainActor in
            var delivered = false
            let fallback = Task { @MainActor in
                do { try await Task.sleep(for: .seconds(1)) }
                catch { return }
                delivered = true
                completion(makeTimeline(from: cachedEntry(), family: context.family))
            }
            let entry = await WidgetBackgroundSync.shared.entry()
            fallback.cancel()
            if !delivered {
                completion(makeTimeline(from: entry, family: context.family))
            }
        }
    }

    private func cachedEntry() -> AssignmentEntry {
        do {
            guard let session = try TACTStore.session() else {
                return AssignmentEntry(date: .now, snapshot: nil, status: .signedOut, rooms: TimetableRooms.values)
            }
            let snapshot = TACTStore.snapshot(for: session.id)
            return AssignmentEntry(date: .now, snapshot: snapshot, status: .ready, rooms: TimetableRooms.values)
        } catch {
            return AssignmentEntry(date: .now, snapshot: nil, status: .delayed, rooms: TimetableRooms.values)
        }
    }

    private func makeTimeline(from cached: AssignmentEntry, family: WidgetFamily) -> Timeline<AssignmentEntry> {
        var entry = cached
        entry.rooms = TimetableRooms.values
        loadSummaries(into: &entry, for: family)
        let lastAttempt = entry.lastAttemptAt ?? entry.snapshot?.syncedAt ?? entry.date
        let scheduled = WidgetSyncSchedule.nextAttempt(after: lastAttempt)
        let midnight = AcademicDay.nextDay(after: entry.date)
        let nextSync = entry.status == .signedOut ? midnight : max(entry.date.addingTimeInterval(5 * 60), scheduled)
        var displayDates = Set(entry.assignments.flatMap {
            [$0.due.addingTimeInterval(-urgentDeadlineInterval), $0.due.addingTimeInterval(-60), $0.due, $0.closes]
        }.filter { entry.date < $0 && $0 < nextSync })
        if midnight <= nextSync { displayDates.insert(midnight) }
        if family != .systemSmall, let timetable = entry.snapshot?.timetable {
            // Keep the end-of-class change available even if WidgetKit delays the next sync.
            let today = TimetableDay(classes: timetable, at: entry.date)
            displayDates.formUnion(today.changeDates.filter { $0 > entry.date })
        }
        if (family.showsSummaries || !Self.usesDynamicDates), entry.snapshot != nil {
            // Update static countdowns independently of TACT requests.
            let interval: TimeInterval = 5 * 60
            let offsets = stride(from: interval, to: nextSync.timeIntervalSince(entry.date), by: interval)
            displayDates.formUnion(offsets.map { entry.date.addingTimeInterval($0) })
        }
        let entries = [entry] + displayDates.sorted().map {
            var future = entry
            future.date = $0
            return future
        }
        return Timeline(entries: entries, policy: .after(nextSync))
    }

    private static var usesDynamicDates: Bool {
        if #available(iOS 18.0, macOS 15.0, *) { return true }
        return false
    }

    private func loadSummaries(into entry: inout AssignmentEntry, for family: WidgetFamily) {
        guard family.showsSummaries, let snapshot = entry.snapshot, let account = snapshot.summaryAccount else { return }
        // Load a few extra entries so the next item can appear when a deadline passes.
        for assignment in snapshot.upcoming(at: entry.date).filter({ $0.isQuiz != true }).prefix(8) {
            entry.summaries[assignment.id] = AssignmentSummaryStore.preview(for: assignment, account: account)
        }
    }
}

struct AssignmentWidgetView: View {
    @Environment(\.widgetFamily) private var family
    var entry: AssignmentEntry

    var body: some View {
        WidgetCard(entry: entry, compact: family == .systemSmall, large: family == .systemLarge,
                   extraLarge: family == .systemExtraLarge, tall: family.isExtraLargePortrait)
            .environment(\.widgetTextScale, WidgetTextSize.saved.scale)
            .containerBackground(MyTactTheme.ColorToken.surface, for: .widget)
            .widgetURL(family.showsSummaries
                       ? entry.assignments.first(where: { $0.detailURL != nil })?.detailURL : nil)
    }
}

@main
struct TACTWidget: Widget {
    private var families: [WidgetFamily] {
        let standard: [WidgetFamily] = [.systemSmall, .systemMedium, .systemLarge, .systemExtraLarge]
        if #available(iOS 27.0, *) { return standard + [.systemExtraLargePortrait] }
        return standard
    }

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "TACTAssignments", provider: AssignmentProvider()) { entry in
            AssignmentWidgetView(entry: entry)
        }
        .configurationDisplayName("TACTの課題・小テスト")
        .description("横長は今日の時間割、大サイズは締切が近い課題とその内容を表示します。")
        .supportedFamilies(families)
        .contentMarginsDisabled()
        .onBackgroundURLSessionEvents(matching: WidgetBackgroundSync.identifier) { _, completion in
            WidgetBackgroundSync.shared.receiveEvents(completion: completion)
        }
    }
}
