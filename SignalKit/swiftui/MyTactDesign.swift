// my tact · Signal kit · Direction F · iOS 17+
// Reference components. Add this file to the app and widget targets when adopting.
import SwiftUI
import UIKit

public enum MyTactTheme {
    public enum ColorToken {
        public static let canvas = adaptive(0xF5F6FA, 0x10162B)
        public static let surface = adaptive(0xFFFFFF, 0x19213A)
        public static let surfaceAlt = adaptive(0xEEF1F9, 0x222E4C)
        public static let text = adaptive(0x18254B, 0xF5F7FF)
        public static let secondary = adaptive(0x596581, 0xB8C1DC)
        public static let border = adaptive(0xD7DCEC, 0x3B486D)
        public static let controlBorder = adaptive(0x7B87A2, 0x8794B2)
        public static let action = adaptive(0x254DE4, 0xB6C8FF)
        public static let focus = action
        public static let onAction = adaptive(0xFFFFFF, 0x142453)
        public static let selected = adaptive(0xE4E9FB, 0x293D72)
        public static let urgent = adaptive(0xA8382E, 0xFFBAAE)
        public static let urgentBackground = adaptive(0xFCEBE6, 0x482C2D)
        public static let warning = adaptive(0x855200, 0xF6D18A)
        public static let warningBackground = adaptive(0xFFF1D6, 0x403321)
        public static let success = adaptive(0x26624F, 0xA7D9BD)
        public static let successBackground = adaptive(0xE7F2EC, 0x243B32)
        public static let brandBlue = Color(uiColor: uiColor(0x254DE4))

        private static func adaptive(_ light: UInt32, _ dark: UInt32) -> Color {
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

    public enum Space {
        public static let xs: CGFloat = 4
        public static let small: CGFloat = 8
        public static let medium: CGFloat = 12
        public static let card: CGFloat = 16
        public static let page: CGFloat = 20
        public static let section: CGFloat = 24
        public static let large: CGFloat = 32
    }

    public enum Radius {
        public static let control: CGFloat = 14
        public static let card: CGFloat = 18
        public static let panel: CGFloat = 24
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

public struct MyTactMark: View {
    private let color: Color
    public init(color: Color = MyTactTheme.ColorToken.action) { self.color = color }
    public var body: some View {
        MyTactMarkShape().fill(color)
            .aspectRatio(1, contentMode: .fit)
            .accessibilityHidden(true)
    }
}

public struct MyTactPrimaryButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled
    public init() {}

    public func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.body.weight(.semibold))
            .foregroundStyle(MyTactTheme.ColorToken.onAction)
            .padding(.horizontal, MyTactTheme.Space.card)
            .padding(.vertical, MyTactTheme.Space.medium)
            .frame(minHeight: 44)
            .background(MyTactTheme.ColorToken.action,
                        in: RoundedRectangle(cornerRadius: MyTactTheme.Radius.control))
            .opacity(!isEnabled ? 0.45 : configuration.isPressed ? 0.8 : 1)
    }
}

public enum MyTactDeadlineTone {
    case neutral, today, urgent, overdue

    fileprivate var foreground: Color {
        switch self {
        case .neutral: MyTactTheme.ColorToken.secondary
        case .today: MyTactTheme.ColorToken.warning
        case .urgent, .overdue: MyTactTheme.ColorToken.urgent
        }
    }

    fileprivate var background: Color {
        switch self {
        case .neutral: MyTactTheme.ColorToken.surfaceAlt
        case .today: MyTactTheme.ColorToken.warningBackground
        case .urgent, .overdue: MyTactTheme.ColorToken.urgentBackground
        }
    }
}

/// A navigation card. This deliberately has no completion checkbox.
/// Pass a localized, explicit deadline and an urgency label from application state.
public struct MyTactAssignmentCard: View {
    private let title: String
    private let course: String
    private let deadline: String
    private let status: String
    private let tone: MyTactDeadlineTone
    private let isQuiz: Bool
    private let open: () -> Void

    public init(title: String, course: String, deadline: String, status: String,
                tone: MyTactDeadlineTone = .neutral, isQuiz: Bool = false,
                open: @escaping () -> Void) {
        self.title = title; self.course = course; self.deadline = deadline
        self.status = status; self.tone = tone; self.isQuiz = isQuiz; self.open = open
    }

    public var body: some View {
        Button(action: open) {
            VStack(alignment: .leading, spacing: MyTactTheme.Space.small) {
                HStack(alignment: .firstTextBaseline, spacing: MyTactTheme.Space.small) {
                    Image(systemName: isQuiz ? "questionmark.square" : "doc.text")
                        .foregroundStyle(MyTactTheme.ColorToken.secondary)
                    Text(title).font(.body.weight(.medium))
                        .foregroundStyle(MyTactTheme.ColorToken.text)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    Image(systemName: "chevron.right").font(.caption.weight(.semibold))
                        .foregroundStyle(MyTactTheme.ColorToken.secondary)
                }
                Text("\(course) · \(isQuiz ? "小テスト" : "課題")")
                    .font(.subheadline).foregroundStyle(MyTactTheme.ColorToken.secondary)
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
                Rectangle().fill(MyTactTheme.ColorToken.border).frame(height: 1)
                    .padding(.top, MyTactTheme.Space.xs)
            }
            .multilineTextAlignment(.leading)
            .padding(.vertical, MyTactTheme.Space.medium)
            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(isQuiz ? "小テスト" : "課題")、\(title)、\(course)、締切 \(deadline)、\(status)")
        .accessibilityHint("詳細を開きます")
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

public struct MyTactSyncStatus: View {
    public enum State { case ready, refreshing, cached, partial, reconnect }
    private let state: State
    private let lastSynced: String?

    /// Supply the last successful sync, not the time of the most recent failed attempt.
    public init(state: State, lastSynced: String?) { self.state = state; self.lastSynced = lastSynced }

    private var copy: String {
        switch state {
        case .ready: "TACTに接続済み"
        case .refreshing: "課題・小テストを取得中"
        case .cached: "保存済みの内容を表示しています"
        case .partial: "一部の講義を更新できませんでした"
        case .reconnect: "TACTへの再接続が必要です"
        }
    }

    public var body: some View {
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
        }
        .foregroundStyle(MyTactTheme.ColorToken.secondary)
        .accessibilityElement(children: .combine)
    }
}

struct MyTactComponents_Previews: PreviewProvider {
    static var previews: some View {
      ScrollView {
        VStack(alignment: .leading, spacing: MyTactTheme.Space.section) {
            HStack(spacing: MyTactTheme.Space.medium) {
                MyTactMark().frame(width: 32, height: 32)
                Text("my tact").font(.title2.weight(.semibold))
            }
            Text("課題").font(.largeTitle.bold())
            MyTactAssignmentCard(title: "構文解析レポート", course: "コンパイラ",
                                 deadline: "12/4 23:59", status: "今日", tone: .today) {}
            MyTactAssignmentCard(title: "第7回 確認テスト", course: "オペレーティング・システム",
                                 deadline: "12/5 12:00", status: "明日", isQuiz: true) {}
            MyTactSyncStatus(state: .ready, lastSynced: "12:28")
            Button("TACTに接続") {}.buttonStyle(MyTactPrimaryButtonStyle())
        }
        .padding(MyTactTheme.Space.page)
    }
    .background(MyTactTheme.ColorToken.canvas)
    .tint(MyTactTheme.ColorToken.action)
    }
}
