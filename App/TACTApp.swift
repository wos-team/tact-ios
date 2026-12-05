import SwiftUI
import WidgetKit

@main
struct TACTApp: App {
    @UIApplicationDelegateAdaptor(SummaryBackgroundRegistration.self) private var summaryRegistration

    init() {
        // The app is Japanese-only; MapKit labels follow the app's language list, not its localizations.
        UserDefaults.standard.set(["ja-JP"], forKey: "AppleLanguages")
    }

    var body: some Scene {
        WindowGroup { AssignmentsView().tint(MyTactTheme.ColorToken.action) }
    }
}

struct AssignmentsView: View {
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.openURL) private var openURL
    @ObservedObject private var summaryWorker = AssignmentSummaryWorker.shared
    @State private var activeTab: Tab = .assignments
    @State private var assignmentPath: [String] = []
    @State private var settingsPath: [String] = []
    @State private var lifePath: [String] = []
    @State private var snapshot: Snapshot?
    @State private var connected = false
    @State private var hasPendingSession = false
    @State private var needsReconnect = false
    @State private var silentReconnect = false
    @State private var triedSilentReconnect = false
    @State private var syncing = false
    @State private var showsSignIn = false
    @State private var showsWidgetSetup = false
    @State private var roomEditor: RoomEditorRequest?
    @State private var rooms = TimetableRooms.values
    @State private var accents = CourseAccents.values
    @AppStorage("finishedWidgetSetup") private var finishedWidgetSetup = false
    @State private var errorMessage: String?
    @State private var lastWidgetAttempt: WidgetSyncAttempt?

    private enum Tab { case assignments, timetable, life, settings }

    private struct RoomEditorRequest: Identifiable {
        let id = UUID()
        let term: TimetableTerm
        var slot: TimetableSlot? = nil
        var allowsImport = true
    }

    private var requiresWidgetSetup: Bool {
        connected && snapshot != nil && !finishedWidgetSetup && !showsSignIn && roomEditor == nil
    }

    var body: some View {
        // Re-tapping the selected tab returns it to its root page.
        TabView(selection: Binding { activeTab } set: { tab in
            if tab == activeTab { resetPath(of: tab) }
            activeTab = tab
        }) {
            assignmentTab
                .tabItem { Label("課題", systemImage: "doc.text") }
                .tag(Tab.assignments)

            WeeklyTimetableView(classes: snapshot?.timetable, rooms: rooms, accents: accents) { term, slot in
                roomEditor = RoomEditorRequest(term: term, slot: slot)
            }
            .tabItem { Label("時間割", systemImage: "calendar") }
            .tag(Tab.timetable)

            lifeTab
                .tabItem { Label("生活", systemImage: "house") }
                .tag(Tab.life)

            settingsTab
                .tabItem { Label("設定", systemImage: "gearshape") }
                .tag(Tab.settings)
        }
        // TACT drops idle sessions (e.g. overnight). The sign-in web view keeps the THERS login cookies,
        // so retry it out of sight; if THERS still has a login it finishes without input, otherwise
        // the 再接続 button stays as before. Invisible but in the window so WebKit keeps running it.
        .background {
            if silentReconnect && !showsSignIn {
                SignInView { cookies in
                    silentReconnect = false
                    Task { await completeSignIn(cookies) }
                }
                .frame(width: 1, height: 1)
                .opacity(0.01)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
            }
        }
        .task(id: silentReconnect) {
            guard silentReconnect else { return }
            try? await Task.sleep(for: .seconds(20))
            silentReconnect = false
        }
        .onChange(of: requiresWidgetSetup, initial: true) { _, required in
            showsWidgetSetup = required
        }
        .fullScreenCover(isPresented: $showsWidgetSetup) {
            WidgetSetupView {
                if activeTab == .settings { activeTab = .assignments }
                finishedWidgetSetup = true
                showsWidgetSetup = false
            }
            .interactiveDismissDisabled()
        }
        .onChange(of: activeTab) { old, tab in
            resetPath(of: old)
            if tab == .settings { lastWidgetAttempt = TACTStore.lastWidgetAttempt }
        }
        .task(id: scenePhase) {
            if scenePhase == .active {
                triedSilentReconnect = false
                rooms = TimetableRooms.values
                accents = CourseAccents.values
                lastWidgetAttempt = TACTStore.lastWidgetAttempt
                await sync(force: false)
                if !Task.isCancelled { AssignmentSummaryWorker.shared.enterForeground() }
            } else if scenePhase == .background {
                AssignmentSummaryWorker.shared.leaveForeground()
            }
        }
        .onOpenURL { url in
            guard url.scheme == "tact-ios", url.host == "assignment", url.pathComponents.count == 2,
                  let session = try? TACTStore.session(),
                  let cached = TACTStore.snapshot(for: session.id), cached.summaryAccount != nil,
                  let assignment = cached.assignments.first(where: { $0.detailURL == url }) else { return }
            snapshot = cached
            activeTab = .assignments
            assignmentPath = [assignment.id]
        }
        .sheet(item: $roomEditor) { request in
            TimetableEditor(timetable: snapshot?.timetable, term: request.term, slot: request.slot,
                            allowsImport: request.allowsImport) {
                rooms = TimetableRooms.values
                accents = CourseAccents.values
            }
        }
        .sheet(isPresented: $showsSignIn) {
            NavigationStack {
                SignInView { cookies in
                    Task { await completeSignIn(cookies) }
                }
                .navigationTitle("TACTに接続")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    // No close button: the sheet closes itself once TACT signs in (a swipe down still cancels).
                    ToolbarItem(placement: .confirmationAction) {
                        ProgressView().accessibilityLabel("接続中")
                    }
                }
            }
        }
    }

    private var assignmentTab: some View {
        NavigationStack(path: $assignmentPath) {
            List {
                Group {
                    header

                    if let snapshot {
                        let now = Date()
                        let assignments = snapshot.upcoming(at: now)
                        MyTactPendingCount(count: assignments.count)
                            .padding(.vertical, MyTactTheme.Space.small)
                        if assignments.isEmpty {
                            ContentUnavailableView(
                                (snapshot.failedCourseCount ?? 0) > 0 ? "課題を取得できませんでした" : "未提出の項目はありません",
                                systemImage: "checkmark.circle"
                            )
                        } else {
                            ForEach(assignments) { assignment in
                                assignmentRow(assignment, snapshot: snapshot, now: now)
                            }
                        }
                        VStack(spacing: MyTactTheme.Space.medium) {
                            Button { assignmentPath.append(Self.submittedPage) } label: {
                                settingsLinkCard("提出済み", systemImage: "checkmark.circle", trailing: "chevron.right")
                            }
                            Button { assignmentPath.append(Self.expiredPage) } label: {
                                settingsLinkCard("期限切れ", systemImage: "clock.badge.xmark", trailing: "chevron.right")
                            }
                        }
                        .buttonStyle(.plain)
                        .padding(.top, MyTactTheme.Space.section)
                        if let next = nextClass(snapshot.timetable, at: now) {
                            MyTactNextClass(heading: next.heading, title: next.title, room: next.room)
                                .padding(.top, MyTactTheme.Space.section)
                        }
                        syncStatus
                            .padding(.top, MyTactTheme.Space.small)
                    } else if !connected && !hasPendingSession && !syncing {
                        connectPrompt
                    } else if syncing {
                        MyTactSyncStatus(state: .refreshing, lastSynced: nil)
                    } else {
                        Button("設定で同期の状態を確認") { activeTab = .settings }
                    }
                }
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)
                .listRowInsets(EdgeInsets(top: 0, leading: MyTactTheme.Space.page,
                                          bottom: 0, trailing: MyTactTheme.Space.page))
            }
            .listStyle(.plain)
            .myTactScreen()
            .navigationTitle("課題")
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: String.self) { id in
                if let snapshot, id == Self.submittedPage || id == Self.expiredPage {
                    let submittedPage = id == Self.submittedPage
                    archivePage(submittedPage ? "提出済み" : "期限切れ",
                                items: submittedPage ? snapshot.submitted() : snapshot.expired(at: .now),
                                snapshot: snapshot)
                } else if let snapshot, let account = snapshot.summaryAccount,
                   let assignment = snapshot.assignments.first(where: { $0.id == id && $0.isQuiz != true }) {
                    AssignmentDetailView(assignment: assignment, account: account)
                        .id(account)
                } else {
                    ContentUnavailableView("課題を表示できません", systemImage: "doc.text")
                }
            }
            .refreshable { await sync(force: true) }
        }
    }

    // Path values for the archive pages; TACT assignment ids never start with "#".
    private static let submittedPage = "#submitted", expiredPage = "#expired"

    private func archivePage(_ title: String, items: [Assignment], snapshot: Snapshot) -> some View {
        let now = Date()
        return List {
            Group {
                if items.isEmpty {
                    ContentUnavailableView("\(title)の項目はありません", systemImage: "tray")
                }
                ForEach(items) { assignmentRow($0, snapshot: snapshot, now: now) }
            }
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)
                .listRowInsets(EdgeInsets(top: 0, leading: MyTactTheme.Space.page,
                                          bottom: 0, trailing: MyTactTheme.Space.page))
        }
        .listStyle(.plain)
        .myTactScreen()
        .navigationTitle(title)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: MyTactTheme.Space.small) {
            Text(Date.now, format: .dateTime.month().day().weekday(.wide).locale(Locale(identifier: "ja_JP")))
                .font(.caption)
                .foregroundStyle(MyTactTheme.ColorToken.secondary)
            MyTactWordmark()
                .frame(height: 30)
                .accessibilityAddTraits(.isHeader)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.top, MyTactTheme.Space.card)
    }

    private var connectPrompt: some View {
        VStack(alignment: .leading, spacing: MyTactTheme.Space.card) {
            Text("課題と時間割を、\nひと目で。")
                .font(.title.bold())
                .foregroundStyle(MyTactTheme.ColorToken.text)
            Text("大学のTACTアカウントで接続します。")
                .font(.subheadline)
                .foregroundStyle(MyTactTheme.ColorToken.secondary)
            Button("TACTに接続") { showsSignIn = true }
                .buttonStyle(MyTactPrimaryButtonStyle())
        }
        .padding(.top, MyTactTheme.Space.large)
    }

    private var syncState: MyTactSyncStatus.State {
        if syncing { return .refreshing }
        if needsReconnect { return .reconnect }
        if errorMessage != nil, snapshot != nil { return .cached }
        if (snapshot?.failedCourseCount ?? 0) > 0 { return .partial }
        return .ready
    }

    private var syncStatus: some View {
        MyTactSyncStatus(state: syncState,
                         lastSynced: snapshot.map { $0.syncedAt.formatted(syncDateFormat) })
    }

    private var settingsTab: some View {
        NavigationStack(path: $settingsPath) {
            ScrollView {
                VStack(alignment: .leading, spacing: MyTactTheme.Space.card) {
                    if connected || hasPendingSession || snapshot != nil {
                        syncStatus
                        if connected || hasPendingSession {
                            Button {
                                Task { await sync(force: true) }
                            } label: {
                                Label("今すぐ更新", systemImage: "arrow.clockwise")
                            }
                            .buttonStyle(MyTactPrimaryButtonStyle())
                            .disabled(syncing)
                        }
                    }

                    // The green banner above already shows the connection; this card only appears when action is needed.
                    let needsSignIn = (!connected && !hasPendingSession) || needsReconnect
                    let failed = snapshot?.failedCourseCount ?? 0
                    if needsSignIn || failed > 0 || errorMessage != nil {
                        settingsCard("TACTアカウント") {
                            if needsSignIn {
                                Button(connected ? "TACTに再接続" : "TACTに接続") { showsSignIn = true }
                                    .buttonStyle(MyTactPrimaryButtonStyle())
                                    .disabled(syncing)
                            }
                            if failed > 0 { settingsNote("\(failed)件の講義を更新できませんでした。") }
                            if let errorMessage { settingsNote(errorMessage) }
                        }
                    }

                    if connected || hasPendingSession || lastWidgetAttempt != nil {
                        NavigationLink(value: "widget") {
                            settingsLinkCard("ウィジェット", systemImage: "square.grid.2x2", trailing: "chevron.right")
                        }
                        .buttonStyle(.plain)
                    }

                    Link(destination: TACTClient.home) {
                        settingsLinkCard("TACTをブラウザで開く", systemImage: "safari", trailing: "arrow.up.right")
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, MyTactTheme.Space.page)
                .padding(.vertical, MyTactTheme.Space.medium)
            }
            .background(MyTactTheme.ColorToken.canvas)
            .navigationTitle("設定")
            .navigationDestination(for: String.self) { _ in
                WidgetSettingsView(snapshot: snapshot, lastAttempt: lastWidgetAttempt)
            }
        }
    }

    /// Campus-life pages; each one is a card here.
    private var lifeTab: some View {
        NavigationStack(path: $lifePath) {
            ScrollView {
                VStack(alignment: .leading, spacing: MyTactTheme.Space.card) {
                    NavigationLink(value: "cafeteria") {
                        settingsLinkCard("学食情報", systemImage: "fork.knife", trailing: "chevron.right")
                    }
                    .buttonStyle(.plain)
                    NavigationLink(value: "campusMap") {
                        settingsLinkCard("キャンパスマップ", systemImage: "map", trailing: "chevron.right")
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, MyTactTheme.Space.page)
                .padding(.vertical, MyTactTheme.Space.medium)
            }
            .background(MyTactTheme.ColorToken.canvas)
            .navigationTitle("生活")
            .navigationDestination(for: String.self) { page in
                if page == "campusMap" { CampusMapView() } else { CafeteriaView() }
            }
        }
    }

    private func resetPath(of tab: Tab) {
        switch tab {
        case .assignments: assignmentPath = []
        case .life: lifePath = []
        case .settings: settingsPath = []
        case .timetable: break // No pushed pages; its sheets block the tab bar while shown.
        }
    }

    /// Kit card with one tappable row: leading icon, headline title and a trailing hint glyph.
    private func settingsLinkCard(_ title: String, systemImage: String, trailing: String) -> some View {
        HStack(spacing: MyTactTheme.Space.medium) {
            Image(systemName: systemImage)
                .foregroundStyle(MyTactTheme.ColorToken.action)
                .accessibilityHidden(true)
            Text(title)
                .font(.headline)
                .foregroundStyle(MyTactTheme.ColorToken.text)
            Spacer(minLength: MyTactTheme.Space.small)
            Image(systemName: trailing)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(MyTactTheme.ColorToken.secondary)
                .accessibilityHidden(true)
        }
        .padding(MyTactTheme.Space.card)
        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
        .background(MyTactTheme.ColorToken.surface, in: RoundedRectangle(cornerRadius: MyTactTheme.Radius.card))
        .contentShape(RoundedRectangle(cornerRadius: MyTactTheme.Radius.card))
    }

    /// Kit card: an 18 pt surface with a headline title, used instead of grouped List sections.
    private func settingsCard<Content: View>(
        _ title: String, description: String? = nil, @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: MyTactTheme.Space.medium) {
            Text(title)
                .font(.headline)
                .foregroundStyle(MyTactTheme.ColorToken.text)
                .accessibilityAddTraits(.isHeader)
            if let description {
                Text(description)
                    .font(.subheadline)
                    .foregroundStyle(MyTactTheme.ColorToken.secondary)
            }
            content()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(MyTactTheme.Space.card)
        .background(MyTactTheme.ColorToken.surface, in: RoundedRectangle(cornerRadius: MyTactTheme.Radius.card))
    }

    private func settingsRow(_ label: String, value: String) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(label).foregroundStyle(MyTactTheme.ColorToken.text)
            Spacer(minLength: MyTactTheme.Space.small)
            Text(value).foregroundStyle(MyTactTheme.ColorToken.secondary).multilineTextAlignment(.trailing)
        }
        .font(.subheadline)
        .accessibilityElement(children: .combine)
    }

    private func settingsNote(_ text: String) -> some View {
        Text(text).font(.footnote).foregroundStyle(MyTactTheme.ColorToken.secondary)
            .fixedSize(horizontal: false, vertical: true)
    }

    private var syncDateFormat: Date.FormatStyle {
        .dateTime.month().day().hour().minute().locale(Locale(identifier: "ja_JP"))
    }

    /// The class in progress today, or the next one that has not started.
    private func nextClass(_ timetable: [TimetableClass]?, at now: Date) -> (heading: String, title: String, room: String?)? {
        guard let timetable else { return nil }
        let today = TimetableDay(classes: timetable, at: now)
        let parts = AcademicDay.calendar.dateComponents([.hour, .minute], from: now)
        let minutes = (parts.hour ?? 0) * 60 + (parts.minute ?? 0)
        let periods = TimetablePeriod.standard
        let period = today.activePeriod ?? today.lessonsByPeriod.keys.sorted().first {
            periods.indices.contains($0 - 1) && periods[$0 - 1].lowerBound > minutes
        }
        guard let period, periods.indices.contains(period - 1),
              let lesson = today.lessonsByPeriod[period]?.first else { return nil }
        let time = periods[period - 1]
        let slot = TimetableSlot(weekday: AcademicDay(on: now).weekday, period: period)
        let label = today.activePeriod == period ? "授業中" : "次の授業"
        return ("\(label) · \(period)限 \(TimetablePeriod.clock(time.lowerBound))–\(TimetablePeriod.clock(time.upperBound))",
                lesson.name, TimetableRooms.room(in: rooms, courseID: lesson.id, slot: slot))
    }

    private func assignmentRow(_ assignment: Assignment, snapshot: Snapshot, now: Date) -> some View {
        let state = assignment.submitted ? (label: "提出済み", tone: MyTactDeadlineTone.neutral) : assignment.deadlineState(at: now)
        let summaryAccount = assignment.isQuiz == true ? nil : snapshot.summaryAccount
        let open: (() -> Void)?
        if summaryAccount != nil {
            open = { assignmentPath.append(assignment.id) }
        } else if let url = assignment.detailURL {
            open = { openURL(url) }
        } else {
            open = nil
        }
        return MyTactAssignmentCard(
            title: assignment.title,
            course: assignment.displayCourse,
            deadline: assignment.hasDeadline
                ? assignment.due.formatted(.dateTime.month().day().weekday().hour().minute()
                    .locale(Locale(identifier: "ja_JP")))
                : "なし",
            status: state.label, tone: state.tone,
            isQuiz: assignment.isQuiz == true,
            accent: CourseAccents.accent(for: assignment.courseID, in: accents)?.color, open: open
        ) {
            if let summaryAccount {
                let preview = AssignmentSummaryStore.preview(for: assignment, account: summaryAccount)
                if let summary = preview?.text, !summary.isEmpty {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(preview?.includesAllPDFs == false ? "要約（一部のPDFを除く）" : "要約")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(MyTactTheme.ColorToken.secondary)
                        Text(summary)
                            .font(.subheadline)
                            .foregroundStyle(MyTactTheme.ColorToken.text)
                            .lineSpacing(3)
                    }
                    .padding(.leading, 10)
                    .overlay(alignment: .leading) {
                        Rectangle().fill(MyTactTheme.ColorToken.border).frame(width: 2)
                    }
                } else if summaryWorker.processing == assignment.id {
                    Text("要約を作成中")
                        .font(.footnote)
                        .foregroundStyle(MyTactTheme.ColorToken.secondary)
                }
            }
        }
    }

    @MainActor
    private func sync(force: Bool) async {
        guard !syncing else { return }

        do {
            let active = try TACTStore.session()
            connected = active != nil
            snapshot = active.flatMap { TACTStore.snapshot(for: $0.id) }
            let pending = try TACTStore.session(pending: true)
            hasPendingSession = pending != nil
            if let pending {
                await fetch(pending, newSession: true)
                return
            }
            guard let active else { return }
            if !force, let snapshot, snapshot.timetable != nil, snapshot.summaryAccount != nil, Date().timeIntervalSince(snapshot.syncedAt) < 5 * 60 { return }
            await fetch(active)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    @MainActor
    private func completeSignIn(_ cookies: [SessionCookie]) async {
        showsSignIn = false
        // A launch-time sync of an older session may still be running; wait so the fresh cookies are not dropped.
        while syncing { try? await Task.sleep(for: .milliseconds(200)) }

        do {
            let session = TACTSession(cookies: cookies)
            try TACTStore.save(session, pending: true)
            hasPendingSession = true
            needsReconnect = false
            await fetch(session, newSession: true)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    @MainActor
    private func fetch(_ session: TACTSession, newSession: Bool = false) async {
        syncing = true
        defer { syncing = false }

        do {
            let updated = try await TACTClient.fetch(using: session)
            try Task.checkCancellation()
            try TACTStore.save(updated)
            if newSession {
                let previous = try TACTStore.session()
                do {
                    try TACTStore.save(session)
                } catch {
                    TACTStore.discardSnapshot(for: session.id)
                    throw error
                }
                try TACTStore.clearPendingSession()
                hasPendingSession = false
                if let previous, previous.id != session.id {
                    TACTStore.discardSnapshot(for: previous.id)
                }
            }
            connected = true
            let stored = TACTStore.snapshot(for: session.id) ?? updated
            snapshot = stored
            if let account = stored.summaryAccount {
                AssignmentSummaryStore.removeAll(except: stored.assignments, account: account)
            }
            needsReconnect = false
            errorMessage = nil
            WidgetCenter.shared.reloadTimelines(ofKind: "TACTAssignments")
            AssignmentSummaryWorker.shared.startAutomaticWork()
        } catch is CancellationError {
            return
        } catch {
            if case TACTError.signInRequired = error {
                needsReconnect = true
                if !newSession && !triedSilentReconnect { // Once per foreground, so a THERS password prompt cannot loop.
                    triedSilentReconnect = true
                    silentReconnect = true
                }
                if newSession {
                    do {
                        try TACTStore.clearPendingSession()
                        hasPendingSession = false
                    } catch {
                        errorMessage = error.localizedDescription
                        return
                    }
                }
            }
            errorMessage = error.localizedDescription
        }
    }
}

private struct WidgetSetupView: View {
    @Environment(\.scenePhase) private var scenePhase
    @State private var checkRequest = 0
    @State private var checking = false
    @State private var checkMessage: String?
    let onFinish: () -> Void

    var body: some View {
        NavigationStack {
            List {
                Section {
                    step(1, "ホーム画面の空いている場所を長押し")
                    step(2, "「編集」→「ウィジェットを追加」を選択")
                    step(3, "「my tact」を検索し、好きなサイズを追加")
                } header: {
                    Text("追加する手順")
                }
                .myTactRows()

                Section {
                    LabeledContent("小・中", value: "締切をひと目で確認")
                    LabeledContent("大型・特大", value: "課題のAI要約も表示")
                } header: {
                    Text("サイズの選び方")
                } footer: {
                    Text("AI要約には iOS 26 以降と、有効な Apple Intelligence が必要です。")
                }

                .myTactRows()

                Section {
                    Button {
                        checkRequest += 1
                    } label: {
                        if checking {
                            ProgressView("追加を確認中")
                        } else {
                            Text("追加を確認")
                        }
                    }
                    .buttonStyle(MyTactPrimaryButtonStyle())
                    .disabled(checking)
                } footer: {
                    Text(checkMessage ?? "追加してアプリに戻ると、自動で確認します。")
                }
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets())
            }
            .myTactScreen()
            .navigationTitle("ウィジェットを追加")
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { checkRequest += 1 }
        }
        .task(id: checkRequest) {
            await checkInstallation(manual: checkRequest > 0)
        }
        .tint(MyTactTheme.ColorToken.action)
    }

    private func step(_ number: Int, _ text: String) -> some View {
        Label {
            Text(text).foregroundStyle(MyTactTheme.ColorToken.text)
        } icon: {
            Text("\(number)")
                .font(.footnote.weight(.bold))
                .foregroundStyle(MyTactTheme.ColorToken.onAction)
                .frame(width: 24, height: 24)
                .background(MyTactTheme.ColorToken.action, in: Circle())
        }
    }

    @MainActor
    private func checkInstallation(manual: Bool) async {
        checking = true
        checkMessage = nil
        defer { if !Task.isCancelled { checking = false } }

        do {
            for delay in [0, 300, 700] {
                if delay > 0 { try await Task.sleep(for: .milliseconds(delay)) }
                let installed = try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Bool, Error>) in
                    WidgetCenter.shared.getCurrentConfigurations { result in
                        continuation.resume(with: result.map { widgets in
                            widgets.contains { $0.kind == "TACTAssignments" }
                        })
                    }
                }
                try Task.checkCancellation()
                if installed {
                    onFinish()
                    return
                }
            }
            if manual {
                checkMessage = "ウィジェットがまだ見つかりません。追加したら、もう一度確認してください。"
            }
        } catch is CancellationError {
            return
        } catch {
            if !Task.isCancelled {
                checkMessage = "追加状況を確認できませんでした。「追加を確認」を押してもう一度お試しください。"
            }
        }
    }
}

/// Live preview of the home-screen widget with the settings it reads from the app group.
struct WidgetSettingsView: View {
    enum PreviewFamily: String, CaseIterable, Identifiable {
        case small = "小", medium = "中", large = "大"
        var id: Self { self }
        // iPhone 17 widget sizes in points.
        var size: CGSize {
            switch self {
            case .small: CGSize(width: 170, height: 170)
            case .medium: CGSize(width: 364, height: 170)
            case .large: CGSize(width: 364, height: 382)
            }
        }
    }

    let snapshot: Snapshot?
    let lastAttempt: WidgetSyncAttempt?
    @AppStorage(WidgetTextSize.key, store: UserDefaults(suiteName: TACTStore.group))
    private var textSize = WidgetTextSize.standard
    @State private var family = PreviewFamily.medium

    private var entry: AssignmentEntry {
        var entry = AssignmentEntry(date: .now, snapshot: snapshot, status: snapshot == nil ? .signedOut : .ready,
                                    rooms: TimetableRooms.values)
        // Preview only: show the coming week's day with the most classes (earliest on a tie) so the timetable row is filled.
        let classes = snapshot?.timetable ?? []
        let calendar = AcademicDay.calendar
        let upcomingDays = [entry.date] + (1..<7).compactMap {
            calendar.date(byAdding: .day, value: $0, to: calendar.startOfDay(for: entry.date))
        }
        entry.timetableDate = upcomingDays.max {
            TimetableDay(classes: classes, at: $0).lessonsByPeriod.count < TimetableDay(classes: classes, at: $1).lessonsByPeriod.count
        }
        if let snapshot, let account = snapshot.summaryAccount {
            for assignment in snapshot.upcoming(at: entry.date).filter({ $0.isQuiz != true }).prefix(3) {
                entry.summaries[assignment.id] = AssignmentSummaryStore.preview(for: assignment, account: account)
            }
        }
        return entry
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: MyTactTheme.Space.card) {
                Picker("プレビューのサイズ", selection: $family) {
                    ForEach(PreviewFamily.allCases) { Text($0.rawValue).tag($0) }
                }
                .pickerStyle(.segmented)

                WidgetCard(entry: entry, compact: family == .small, large: family == .large)
                    .environment(\.widgetTextScale, textSize.scale)
                    .frame(width: family.size.width, height: family.size.height)
                    .background {
                        RoundedRectangle(cornerRadius: 22)
                            .fill(MyTactTheme.ColorToken.surface)
                            .shadow(color: .black.opacity(0.08), radius: 12, y: 4)
                    }
                    .frame(maxWidth: .infinity)
                    .animation(.snappy, value: family)
                    .animation(.snappy, value: textSize)
                    .accessibilityLabel("ウィジェットのプレビュー")

                VStack(alignment: .leading, spacing: MyTactTheme.Space.medium) {
                    Text("文字サイズ")
                        .font(.headline)
                        .foregroundStyle(MyTactTheme.ColorToken.text)
                        .accessibilityAddTraits(.isHeader)
                    Picker("文字サイズ", selection: $textSize) {
                        ForEach(WidgetTextSize.allCases) { Text($0.label).tag($0) }
                    }
                    .pickerStyle(.segmented)
                    Text("ホーム画面のウィジェットにもすぐ反映されます。")
                        .font(.footnote)
                        .foregroundStyle(MyTactTheme.ColorToken.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(MyTactTheme.Space.card)
                .background(MyTactTheme.ColorToken.surface, in: RoundedRectangle(cornerRadius: MyTactTheme.Radius.card))

                VStack(alignment: .leading, spacing: MyTactTheme.Space.medium) {
                    Text("自動同期")
                        .font(.headline)
                        .foregroundStyle(MyTactTheme.ColorToken.text)
                        .accessibilityAddTraits(.isHeader)
                    LabeledContent("状態", value: lastAttempt?.result ?? "実行記録なし")
                    if let lastAttempt {
                        LabeledContent("最終実行", value: lastAttempt.finishedAt.formatted(
                            .dateTime.month().day().hour().minute().locale(Locale(identifier: "ja_JP"))))
                    }
                }
                .foregroundStyle(MyTactTheme.ColorToken.text)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(MyTactTheme.Space.card)
                .background(MyTactTheme.ColorToken.surface, in: RoundedRectangle(cornerRadius: MyTactTheme.Radius.card))
            }
            .padding(.horizontal, MyTactTheme.Space.page)
            .padding(.vertical, MyTactTheme.Space.medium)
        }
        .background(MyTactTheme.ColorToken.canvas)
        .navigationTitle("ウィジェット")
        .onChange(of: textSize) { WidgetCenter.shared.reloadTimelines(ofKind: "TACTAssignments") }
    }
}
