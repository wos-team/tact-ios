import SwiftUI

/// 学食情報: pick a cafeteria and a date, then read the co-op's posters and whether it is open now.
struct CafeteriaView: View {
    private enum Load {
        case loading
        /// Hours text for today and for the selected menu date (nil when the co-op calendar has none).
        case loaded(CafeteriaMenu, today: String?, selected: String?)
        case failed
    }

    /// Students usually eat at the same place, so the last cafeteria opens next time.
    @AppStorage("cafeteriaID") private var cafeteriaID = Cafeteria.all[0].id
    @Environment(\.scenePhase) private var scenePhase
    @State private var day = 0
    /// The Japan date of the last load: menu dates and today's hours move on at midnight.
    @State private var loadedOn = CafeteriaClient.today()
    @State private var load = Load.loading
    @State private var hoursByMonth: [String: [String: [Int: String]]] = [:]
    @State private var zoomed: URL?
    @State private var retry = 0

    private var cafeteria: Cafeteria { Cafeteria.all.first { $0.id == cafeteriaID } ?? Cafeteria.all[0] }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: MyTactTheme.Space.card) {
                cafeteriaPicker

                switch load {
                case .loading:
                    ProgressView("読み込み中").frame(maxWidth: .infinity, minHeight: 120)
                case .failed:
                    Text("メニューを読み込めませんでした。")
                        .font(.subheadline)
                        .foregroundStyle(MyTactTheme.ColorToken.secondary)
                    Button("再読み込み") { retry += 1 }
                        .buttonStyle(MyTactPrimaryButtonStyle())
                case .loaded(let menu, let today, let selected):
                    dayPicker(menu.days)
                    hoursCard(menu: menu, today: today, selected: selected)
                    if !cafeteria.postsMenus {
                        note("\(cafeteria.name)はメニューを掲載していません。生協のお知らせを表示しています。")
                    } else if menu.posters.isEmpty {
                        note("メニュー情報なし")
                    }
                    ForEach(menu.posters, id: \.self) { poster in
                        Button { zoomed = CafeteriaClient.fullSize(poster) } label: {
                            PosterImage(url: poster)
                                .clipShape(RoundedRectangle(cornerRadius: MyTactTheme.Radius.card))
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(cafeteria.postsMenus ? "メニューのポスター画像" : "お知らせの画像")
                        .accessibilityHint("拡大して表示")
                    }
                    Text("メニューとカロリーは名大生協のサイネージ画像をそのまま表示しています。")
                        .font(.footnote)
                        .foregroundStyle(MyTactTheme.ColorToken.secondary)
                }
            }
            .padding(.horizontal, MyTactTheme.Space.page)
            .padding(.vertical, MyTactTheme.Space.medium)
        }
        .background(MyTactTheme.ColorToken.canvas)
        .navigationTitle("学食情報")
        .task(id: [cafeteriaID, day, retry]) { await reload() }
        .onChange(of: scenePhase) { _, phase in
            // Back from the background on a later day: start again from the first menu date.
            if phase == .active, CafeteriaClient.today() != loadedOn {
                day = 0
                retry += 1
            }
        }
        .fullScreenCover(isPresented: Binding { zoomed != nil } set: { if !$0 { zoomed = nil } }) {
            if let zoomed { PosterViewer(url: zoomed) }
        }
    }

    private var cafeteriaPicker: some View {
        ScrollViewReader { proxy in
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: MyTactTheme.Space.small) {
                    ForEach(Cafeteria.all) { option in
                        chip(option.name, selected: option.id == cafeteriaID, filled: true) {
                            cafeteriaID = option.id
                            day = 0 // Each cafeteria lists its own dates.
                        }
                        .id(option.id)
                    }
                }
            }
            .onAppear { proxy.scrollTo(cafeteriaID) }
        }
    }

    private func dayPicker(_ days: [CafeteriaMenu.Day]) -> some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: MyTactTheme.Space.small) {
                ForEach(days, id: \.self) { option in
                    chip(Self.label(of: option), selected: option.index == day, filled: false) { day = option.index }
                }
            }
        }
    }

    /// Cafeterias use filled chips and dates tinted ones, so the two rows read as two levels.
    private func chip(_ title: String, selected: Bool, filled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.subheadline.weight(selected ? .semibold : .regular))
                .foregroundStyle(!selected ? MyTactTheme.ColorToken.text
                                 : filled ? MyTactTheme.ColorToken.onAction : MyTactTheme.ColorToken.action)
                .padding(.horizontal, MyTactTheme.Space.card)
                .frame(minWidth: 44, minHeight: 44)
                .background(!selected ? MyTactTheme.ColorToken.surface
                            : filled ? MyTactTheme.ColorToken.action : MyTactTheme.ColorToken.selected,
                            in: RoundedRectangle(cornerRadius: MyTactTheme.Radius.control))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    /// Open-now status (refreshed every minute) with today's hours in small text, the selected date's hours,
    /// and walking directions to the cafeteria.
    private func hoursCard(menu: CafeteriaMenu, today: String?, selected: String?) -> some View {
        let date = menu.days.first { $0.index == day }.flatMap { CafeteriaClient.date(of: $0.label) }
        let now = CafeteriaClient.today()
        let isToday = date.map { $0.year == now.year && $0.month == now.month && $0.day == now.day } ?? true
        return HStack(spacing: MyTactTheme.Space.medium) {
            VStack(alignment: .leading, spacing: MyTactTheme.Space.xs) {
                if let today {
                    TimelineView(.everyMinute) { context in
                        statusBadge(CafeteriaClient.status(of: today, at: context.date))
                    }
                    Text("本日 \(today)")
                } else {
                    Text("本日の営業時間情報なし")
                }
                if !isToday, let date, let label = CafeteriaClient.label(of: date) {
                    Text("\(label) \(selected ?? "営業時間情報なし")")
                }
            }
            .font(.footnote)
            .foregroundStyle(MyTactTheme.ColorToken.secondary)
            Spacer(minLength: 0)
            if let place = Campus.bundled.places.first(where: { $0.name == cafeteria.place }) {
                DirectionsButton(building: place)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(MyTactTheme.Space.card)
        .background(MyTactTheme.ColorToken.surface, in: RoundedRectangle(cornerRadius: MyTactTheme.Radius.card))
    }

    @ViewBuilder
    private func statusBadge(_ status: CafeteriaClient.OpeningStatus?) -> some View {
        if let status {
            let (title, color, fill) = Self.style(of: status)
            Label {
                Text(title)
            } icon: {
                Circle().fill(color).frame(width: 8, height: 8)
            }
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(color)
            .padding(.horizontal, MyTactTheme.Space.medium)
            .padding(.vertical, 6)
            .background(fill, in: Capsule())
            .padding(.bottom, MyTactTheme.Space.xs)
        }
    }

    private static func style(of status: CafeteriaClient.OpeningStatus) -> (String, Color, Color) {
        switch status {
        case .open: ("営業中", MyTactTheme.ColorToken.success, MyTactTheme.ColorToken.successBackground)
        case .closingSoon: ("まもなく営業時間外", MyTactTheme.ColorToken.warning, MyTactTheme.ColorToken.warningBackground)
        case .closed: ("営業時間外", MyTactTheme.ColorToken.urgent, MyTactTheme.ColorToken.urgentBackground)
        }
    }

    /// "12/7 (月)"; the co-op's own text when it is not a date.
    private static func label(of day: CafeteriaMenu.Day) -> String {
        CafeteriaClient.date(of: day.label).flatMap(CafeteriaClient.label(of:))
            ?? day.label.precomposedStringWithCompatibilityMapping
    }

    private func note(_ text: String) -> some View {
        Text(text)
            .font(.subheadline)
            .foregroundStyle(MyTactTheme.ColorToken.secondary)
    }

    @MainActor
    private func reload() async {
        load = .loading
        let today = CafeteriaClient.today()
        loadedOn = today
        do {
            let menu = try await CafeteriaClient.menu(for: cafeteria, day: day)
            try Task.checkCancellation()
            // With no menu dates (e.g. a closed week) the selected date is today.
            let date = menu.days.first { $0.index == day }.flatMap { CafeteriaClient.date(of: $0.label) } ?? today
            let todayHours = await hours(on: today)
            let selectedHours = await hours(on: date)
            // A newer load (another cafeteria or date) owns the screen now.
            try Task.checkCancellation()
            load = .loaded(menu, today: todayHours, selected: selectedHours)
        } catch is CancellationError {
            return
        } catch {
            if !Task.isCancelled { load = .failed }
        }
    }

    /// Hours from the co-op calendar, or nil when the page, shop or day is missing (shown as 情報なし).
    @MainActor
    private func hours(on date: DateComponents) async -> String? {
        guard let year = date.year, let month = date.month, let day = date.day else { return nil }
        let key = "\(year)-\(month)"
        if hoursByMonth[key] == nil {
            hoursByMonth[key] = try? await CafeteriaClient.hours(year: year, month: month)
        }
        return hoursByMonth[key]?[cafeteria.hoursName]?[day]
    }
}

/// A full-size poster with pinch and double-tap zoom.
private struct PosterViewer: View {
    let url: URL
    @Environment(\.dismiss) private var dismiss
    @State private var zoom: CGFloat = 1
    @GestureState private var pinch: CGFloat = 1

    var body: some View {
        NavigationStack {
            GeometryReader { geometry in
                ScrollView([.horizontal, .vertical]) {
                    PosterImage(url: url)
                        .frame(width: geometry.size.width * zoom * pinch)
                }
                .gesture(MagnifyGesture()
                    .updating($pinch) { value, state, _ in state = value.magnification }
                    .onEnded { zoom = min(max(zoom * $0.magnification, 1), 4) })
                .onTapGesture(count: 2) { zoom = zoom > 1 ? 1 : 2.5 }
            }
            .background(MyTactTheme.ColorToken.canvas)
            .accessibilityLabel("メニューのポスター画像")
            .navigationTitle("メニュー")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("閉じる") { dismiss() }.myTactToolbarConfirm()
                }
            }
        }
    }
}

private struct PosterImage: View {
    let url: URL

    var body: some View {
        AsyncImage(url: url) { phase in
            switch phase {
            case .success(let image):
                image.resizable().scaledToFit()
            case .failure:
                Text("画像を読み込めませんでした")
                    .font(.subheadline)
                    .foregroundStyle(MyTactTheme.ColorToken.secondary)
                    .frame(maxWidth: .infinity, minHeight: 120)
            default:
                ProgressView().frame(maxWidth: .infinity, minHeight: 200)
            }
        }
    }
}
