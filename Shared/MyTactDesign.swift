// my tact · Signal kit (Direction F). Adapted from SignalKit/swiftui for the app and widget targets.
import SwiftUI
import UIKit

enum MyTactTheme {
    enum ColorToken {
        static let canvas = adaptive(0xF5F6FA, 0x10162B)
        static let surface = adaptive(0xFFFFFF, 0x19213A)
        static let surfaceAlt = adaptive(0xEEF1F9, 0x222E4C)
        static let text = adaptive(0x18254B, 0xF5F7FF)
        static let secondary = adaptive(0x596581, 0xB8C1DC)
        static let border = adaptive(0xD7DCEC, 0x3B486D)
        static let controlBorder = adaptive(0x7B87A2, 0x8794B2)
        static let action = adaptive(0x254DE4, 0xB6C8FF)
        static let focus = action
        static let onAction = adaptive(0xFFFFFF, 0x142453)
        static let selected = adaptive(0xE4E9FB, 0x293D72)
        static let urgent = adaptive(0xA8382E, 0xFFBAAE)
        static let urgentBackground = adaptive(0xFCEBE6, 0x482C2D)
        static let warning = adaptive(0x855200, 0xF6D18A)
        static let warningBackground = adaptive(0xFFF1D6, 0x403321)
        static let success = adaptive(0x26624F, 0xA7D9BD)
        static let successBackground = adaptive(0xE7F2EC, 0x243B32)
        static let brandBlue = Color(uiColor: uiColor(0x254DE4))

        fileprivate static func adaptive(_ light: UInt32, _ dark: UInt32) -> Color {
            Color(uiColor: UIColor { traits in
                uiColor(traits.userInterfaceStyle == .dark ? dark : light)
            })
        }

        private static func uiColor(_ hex: UInt32) -> UIColor {
            UIColor(red: CGFloat((hex >> 16) & 255) / 255,
                    green: CGFloat((hex >> 8) & 255) / 255,
                    blue: CGFloat(hex & 255) / 255, alpha: 1)
        }
    }

    enum Space {
        static let xs: CGFloat = 4
        static let small: CGFloat = 8
        static let medium: CGFloat = 12
        static let card: CGFloat = 16
        static let page: CGFloat = 20
        static let section: CGFloat = 24
        static let large: CGFloat = 32
    }

    enum Radius {
        static let control: CGFloat = 14
        static let card: CGFloat = 18
        static let panel: CGFloat = 24
    }
}

extension View {
    /// Canvas background for List and Form screens.
    func myTactScreen() -> some View {
        scrollContentBackground(.hidden)
            .background(MyTactTheme.ColorToken.canvas)
    }

    /// Surface fill for grouped List and Form rows.
    func myTactRows() -> some View {
        listRowBackground(MyTactTheme.ColorToken.surface)
    }
}

/// Selected t: signature, using the exact outlined Space Grotesk glyph geometry.
private struct MyTactMarkShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: 39.12, y: 67))
        path.addCurve(to: CGPoint(x: 34.16, y: 65.14), control1: CGPoint(x: 37.0947, y: 67), control2: CGPoint(x: 35.4413, y: 66.38))
        path.addCurve(to: CGPoint(x: 32.3, y: 60.056), control1: CGPoint(x: 32.92, y: 63.8587), control2: CGPoint(x: 32.3, y: 62.164))
        path.addLine(to: CGPoint(x: 32.3, y: 42.696))
        path.addLine(to: CGPoint(x: 24.612, y: 42.696))
        path.addLine(to: CGPoint(x: 24.612, y: 36.248))
        path.addLine(to: CGPoint(x: 32.3, y: 36.248))
        path.addLine(to: CGPoint(x: 32.3, y: 26.7))
        path.addLine(to: CGPoint(x: 40.112, y: 26.7))
        path.addLine(to: CGPoint(x: 40.112, y: 36.248))
        path.addLine(to: CGPoint(x: 48.544, y: 36.248))
        path.addLine(to: CGPoint(x: 48.544, y: 42.696))
        path.addLine(to: CGPoint(x: 40.112, y: 42.696))
        path.addLine(to: CGPoint(x: 40.112, y: 58.692))
        path.addCurve(to: CGPoint(x: 41.848, y: 60.552), control1: CGPoint(x: 40.112, y: 59.932), control2: CGPoint(x: 40.6907, y: 60.552))
        path.addLine(to: CGPoint(x: 47.8, y: 60.552))
        path.addLine(to: CGPoint(x: 47.8, y: 67))
        path.addLine(to: CGPoint(x: 39.12, y: 67))
        path.closeSubpath()
        path.move(to: CGPoint(x: 58.6534, y: 67.868))
        path.addCurve(to: CGPoint(x: 54.4374, y: 66.256), control1: CGPoint(x: 57.0001, y: 67.868), control2: CGPoint(x: 55.5947, y: 67.3307))
        path.addCurve(to: CGPoint(x: 52.7634, y: 61.978), control1: CGPoint(x: 53.3214, y: 65.14), control2: CGPoint(x: 52.7634, y: 63.714))
        path.addCurve(to: CGPoint(x: 54.4374, y: 57.762), control1: CGPoint(x: 52.7634, y: 60.242), control2: CGPoint(x: 53.3214, y: 58.8367))
        path.addCurve(to: CGPoint(x: 58.6534, y: 56.088), control1: CGPoint(x: 55.5947, y: 56.646), control2: CGPoint(x: 57.0001, y: 56.088))
        path.addCurve(to: CGPoint(x: 62.8694, y: 57.762), control1: CGPoint(x: 60.3481, y: 56.088), control2: CGPoint(x: 61.7534, y: 56.646))
        path.addCurve(to: CGPoint(x: 64.5434, y: 61.978), control1: CGPoint(x: 63.9854, y: 58.8367), control2: CGPoint(x: 64.5434, y: 60.242))
        path.addCurve(to: CGPoint(x: 62.8694, y: 66.256), control1: CGPoint(x: 64.5434, y: 63.714), control2: CGPoint(x: 63.9854, y: 65.14))
        path.addCurve(to: CGPoint(x: 58.6534, y: 67.868), control1: CGPoint(x: 61.7534, y: 67.3307), control2: CGPoint(x: 60.3481, y: 67.868))
        path.closeSubpath()
        path.move(to: CGPoint(x: 58.6534, y: 47.16))
        path.addCurve(to: CGPoint(x: 54.4374, y: 45.548), control1: CGPoint(x: 57.0001, y: 47.16), control2: CGPoint(x: 55.5947, y: 46.6227))
        path.addCurve(to: CGPoint(x: 52.7634, y: 41.27), control1: CGPoint(x: 53.3214, y: 44.432), control2: CGPoint(x: 52.7634, y: 43.006))
        path.addCurve(to: CGPoint(x: 54.4374, y: 37.054), control1: CGPoint(x: 52.7634, y: 39.534), control2: CGPoint(x: 53.3214, y: 38.1287))
        path.addCurve(to: CGPoint(x: 58.6534, y: 35.38), control1: CGPoint(x: 55.5947, y: 35.938), control2: CGPoint(x: 57.0001, y: 35.38))
        path.addCurve(to: CGPoint(x: 62.8694, y: 37.054), control1: CGPoint(x: 60.3481, y: 35.38), control2: CGPoint(x: 61.7534, y: 35.938))
        path.addCurve(to: CGPoint(x: 64.5434, y: 41.27), control1: CGPoint(x: 63.9854, y: 38.1287), control2: CGPoint(x: 64.5434, y: 39.534))
        path.addCurve(to: CGPoint(x: 62.8694, y: 45.548), control1: CGPoint(x: 64.5434, y: 43.006), control2: CGPoint(x: 63.9854, y: 44.432))
        path.addCurve(to: CGPoint(x: 58.6534, y: 47.16), control1: CGPoint(x: 61.7534, y: 46.6227), control2: CGPoint(x: 60.3481, y: 47.16))
        path.closeSubpath()
        let scale = min(rect.width, rect.height) / 48
        return path.applying(CGAffineTransform(a: scale, b: 0, c: 0, d: scale,
            tx: rect.minX + (rect.width - 48 * scale) / 2 - 21 * scale,
            ty: rect.minY + (rect.height - 48 * scale) / 2 - 24 * scale))
    }
}

struct MyTactMark: View {
    var color: Color = MyTactTheme.ColorToken.action
    var body: some View {
        MyTactMarkShape().fill(color)
            .aspectRatio(1, contentMode: .fit)
            .accessibilityHidden(true)
    }
}

/// Exact outlined wordmark from the app's asset catalog (BrandWordmark).
struct MyTactWordmark: View {
    var body: some View {
        Image("BrandWordmark").resizable().scaledToFit().accessibilityLabel("my tact")
    }
}

/// Per-course accent picked in the room editor. `.blue` is the kit action color.
enum CourseAccent: String, CaseIterable, Identifiable {
    case blue, teal, green, orange, pink, purple

    var id: String { rawValue }
    var label: String {
        switch self {
        case .blue: "青"
        case .teal: "水色"
        case .green: "緑"
        case .orange: "橙"
        case .pink: "桃"
        case .purple: "紫"
        }
    }
    var color: Color {
        switch self {
        case .blue: MyTactTheme.ColorToken.action
        case .teal: MyTactTheme.ColorToken.adaptive(0x0A7C8C, 0x7FD8E3)
        case .green: MyTactTheme.ColorToken.adaptive(0x2E7D32, 0x9BD9A0)
        case .orange: MyTactTheme.ColorToken.adaptive(0xB85600, 0xFFC28A)
        case .pink: MyTactTheme.ColorToken.adaptive(0xC2185B, 0xFFA8C8)
        case .purple: MyTactTheme.ColorToken.adaptive(0x6A3FC7, 0xCDB6FF)
        }
    }
}

extension View {
    /// A sheet's single toolbar action: trailing, semibold, filled in the kit action tint.
    func myTactToolbarConfirm() -> some View {
        fontWeight(.semibold).buttonStyle(.borderedProminent).tint(MyTactTheme.ColorToken.action)
    }
}

struct MyTactPrimaryButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.body.weight(.semibold))
            .foregroundStyle(MyTactTheme.ColorToken.onAction)
            .padding(.horizontal, MyTactTheme.Space.card)
            .padding(.vertical, MyTactTheme.Space.medium)
            .frame(maxWidth: .infinity, minHeight: 44)
            .background(MyTactTheme.ColorToken.action,
                        in: RoundedRectangle(cornerRadius: MyTactTheme.Radius.control))
            .opacity(!isEnabled ? 0.45 : configuration.isPressed ? 0.8 : 1)
    }
}

enum MyTactDeadlineTone {
    case neutral, today, urgent, overdue

    var foreground: Color {
        switch self {
        case .neutral: MyTactTheme.ColorToken.secondary
        case .today: MyTactTheme.ColorToken.warning
        case .urgent, .overdue: MyTactTheme.ColorToken.urgent
        }
    }

    var background: Color {
        switch self {
        case .neutral: MyTactTheme.ColorToken.surfaceAlt
        case .today: MyTactTheme.ColorToken.warningBackground
        case .urgent, .overdue: MyTactTheme.ColorToken.urgentBackground
        }
    }
}

extension Assignment {
    /// Urgency label and tone; keeps the existing three-hour urgent threshold.
    func deadlineState(at now: Date) -> (label: String, tone: MyTactDeadlineTone) {
        guard hasDeadline else { return ("締切なし", .neutral) }
        let calendar = Calendar.current
        if due <= now { return ("締切超過", .overdue) }
        if due.timeIntervalSince(now) <= 3 * 60 * 60 { return ("3時間以内", .urgent) }
        if calendar.isDate(due, inSameDayAs: now) { return ("今日締切", .today) }
        if let tomorrow = calendar.date(byAdding: .day, value: 1, to: now),
           calendar.isDate(due, inSameDayAs: tomorrow) { return ("明日", .neutral) }
        return ("未提出", .neutral)
    }
}

/// A flat assignment row with a fine rule. It opens a detail view or TACT; it is not a completion control.
struct MyTactAssignmentCard<Detail: View>: View {
    let title: String
    let course: String
    let deadline: String
    let status: String
    let tone: MyTactDeadlineTone
    let isQuiz: Bool
    let accent: Color?
    let open: (() -> Void)?
    let detail: Detail

    init(title: String, course: String, deadline: String, status: String,
         tone: MyTactDeadlineTone = .neutral, isQuiz: Bool = false, accent: Color? = nil,
         open: (() -> Void)? = nil, @ViewBuilder detail: () -> Detail) {
        self.title = title; self.course = course; self.deadline = deadline
        self.status = status; self.tone = tone; self.isQuiz = isQuiz; self.accent = accent
        self.open = open; self.detail = detail()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: MyTactTheme.Space.small) {
            if let open {
                Button(action: open) { header }
                    .buttonStyle(.plain)
                    .accessibilityHint("詳細を開きます")
            } else {
                header
            }
            detail
            Rectangle().fill(MyTactTheme.ColorToken.border).frame(height: 1)
                .padding(.top, MyTactTheme.Space.xs)
                .accessibilityHidden(true)
        }
        .padding(.top, MyTactTheme.Space.medium)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: MyTactTheme.Space.small) {
            HStack(alignment: .firstTextBaseline, spacing: MyTactTheme.Space.small) {
                Image(systemName: isQuiz ? "questionmark.square" : "doc.text")
                    .foregroundStyle(accent ?? MyTactTheme.ColorToken.secondary)
                Text(title).font(.body.weight(.medium))
                    .foregroundStyle(MyTactTheme.ColorToken.text)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                if open != nil {
                    Image(systemName: "chevron.right").font(.caption.weight(.semibold))
                        .foregroundStyle(MyTactTheme.ColorToken.secondary)
                }
            }
            Text("\(course) · \(isQuiz ? "小テスト" : "課題")")
                .font(.subheadline).foregroundStyle(accent ?? MyTactTheme.ColorToken.secondary)
                .fixedSize(horizontal: false, vertical: true)
            ViewThatFits(in: .horizontal) {
                HStack {
                    deadlineLabel
                    Spacer(minLength: MyTactTheme.Space.small)
                    statusLabel
                }
                VStack(alignment: .leading, spacing: MyTactTheme.Space.small) {
                    deadlineLabel
                    statusLabel
                }
            }
        }
        .multilineTextAlignment(.leading)
        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
        .contentShape(Rectangle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(isQuiz ? "小テスト" : "課題")、\(title)、\(course)、締切 \(deadline)、\(status)")
    }

    private var deadlineLabel: some View {
        Text("締切 \(deadline)").font(.caption).monospacedDigit()
            .foregroundStyle(MyTactTheme.ColorToken.secondary)
    }

    private var statusLabel: some View {
        Text(status).font(.caption.weight(.semibold)).monospacedDigit()
            .foregroundStyle(tone.foreground)
            .padding(.horizontal, MyTactTheme.Space.small)
            .padding(.vertical, MyTactTheme.Space.xs)
            .background(tone.background, in: Capsule())
    }
}

extension MyTactAssignmentCard where Detail == EmptyView {
    init(title: String, course: String, deadline: String, status: String,
         tone: MyTactDeadlineTone = .neutral, isQuiz: Bool = false, open: (() -> Void)? = nil) {
        self.init(title: title, course: course, deadline: deadline, status: status,
                  tone: tone, isQuiz: isQuiz, open: open) { EmptyView() }
    }
}

struct MyTactSyncStatus: View {
    enum State { case ready, refreshing, cached, partial, reconnect }
    let state: State
    /// The last successful sync, not the most recent failed attempt.
    let lastSynced: String?

    private var copy: String {
        switch state {
        case .ready: "TACTに接続済み"
        case .refreshing: "課題・小テストを取得中"
        case .cached: "保存済みの内容を表示しています"
        case .partial: "一部の講義を更新できませんでした"
        case .reconnect: "TACTへの再接続が必要です"
        }
    }

    private var colors: (Color, Color) {
        switch state {
        case .ready: (MyTactTheme.ColorToken.success, MyTactTheme.ColorToken.successBackground)
        case .refreshing: (MyTactTheme.ColorToken.secondary, MyTactTheme.ColorToken.surfaceAlt)
        case .cached, .partial: (MyTactTheme.ColorToken.warning, MyTactTheme.ColorToken.warningBackground)
        case .reconnect: (MyTactTheme.ColorToken.urgent, MyTactTheme.ColorToken.urgentBackground)
        }
    }

    var body: some View {
        HStack(alignment: .top, spacing: MyTactTheme.Space.small) {
            if state == .refreshing {
                ProgressView().controlSize(.small).accessibilityHidden(true)
            } else {
                Image(systemName: state == .ready ? "checkmark.circle" : "exclamationmark.circle")
                    .accessibilityHidden(true)
            }
            VStack(alignment: .leading, spacing: MyTactTheme.Space.xs) {
                Text(copy).font(.footnote)
                if let lastSynced {
                    Text("最終同期 \(lastSynced)").font(.caption).monospacedDigit()
                }
            }
            Spacer(minLength: 0)
        }
        .foregroundStyle(colors.0)
        .padding(MyTactTheme.Space.medium)
        .background(colors.1, in: RoundedRectangle(cornerRadius: MyTactTheme.Radius.control))
        .accessibilityElement(children: .combine)
    }
}

/// The prominent pending count. Uses Space Grotesk if the app registers it, else a rounded fallback.
struct MyTactPendingCount: View {
    @ScaledMetric(relativeTo: .largeTitle) private var countSize: CGFloat = 76
    let count: Int

    private var displayFont: Font {
        if UIFont(name: "SpaceGrotesk-Bold", size: countSize) != nil {
            return .custom("SpaceGrotesk-Bold", size: countSize)
        }
        return .system(size: countSize, weight: .bold, design: .rounded)
    }

    private var number: some View {
        Text(String(format: "%02d", max(0, count))).font(displayFont).monospacedDigit()
            .foregroundStyle(MyTactTheme.ColorToken.action)
    }

    private var description: some View {
        Text("未提出の\n課題・小テスト").font(.subheadline)
            .foregroundStyle(MyTactTheme.ColorToken.text)
    }

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: MyTactTheme.Space.card) { number; description }
            VStack(alignment: .leading, spacing: MyTactTheme.Space.small) { number; description }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("未提出の課題・小テスト、\(max(0, count))件")
    }
}

struct MyTactNextClass: View {
    let heading: String
    let title: String
    let room: String?

    var body: some View {
        VStack(alignment: .leading, spacing: MyTactTheme.Space.small) {
            Text(heading).font(.caption.weight(.semibold)).monospacedDigit()
                .foregroundStyle(MyTactTheme.ColorToken.action)
            Text(title).font(.headline).fixedSize(horizontal: false, vertical: true)
                .foregroundStyle(MyTactTheme.ColorToken.text)
            Text(room ?? "教室未登録").font(.subheadline)
                .foregroundStyle(MyTactTheme.ColorToken.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(MyTactTheme.Space.card)
        .background(MyTactTheme.ColorToken.selected,
                    in: RoundedRectangle(cornerRadius: MyTactTheme.Radius.card))
        .accessibilityElement(children: .combine)
    }
}
