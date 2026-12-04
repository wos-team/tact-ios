import SwiftUI
import UIKit

/// F's prominent count. The bundled artwork carries the exact brand lettering.
/// Counts use Space Grotesk when installed by the app, or a native rounded fallback.
public struct MyTactPendingCount: View {
    @ScaledMetric(relativeTo: .largeTitle) private var countSize: CGFloat = 76
    private let count: Int
    public init(count: Int) { self.count = max(0, count) }

    private var displayFont: Font {
        if UIFont(name: "SpaceGrotesk-Bold", size: countSize) != nil {
            return .custom("SpaceGrotesk-Bold", size: countSize)
        }
        return .system(size: countSize, weight: .bold, design: .rounded)
    }

    private var number: some View {
        Text(String(format: "%02d", count)).font(displayFont).monospacedDigit()
            .foregroundStyle(MyTactTheme.ColorToken.action)
    }

    private var description: some View {
        Text("未提出の\n課題・小テスト").font(.subheadline)
            .foregroundStyle(MyTactTheme.ColorToken.text)
    }

    public var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: MyTactTheme.Space.card) { number; description }
            VStack(alignment: .leading, spacing: MyTactTheme.Space.small) { number; description }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("未提出の課題・小テスト、\(count)件")
    }
}

public struct MyTactNextClass: View {
    private let title: String
    private let time: String
    private let room: String?
    public init(title: String, time: String, room: String?) {
        self.title = title; self.time = time; self.room = room
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: MyTactTheme.Space.small) {
            Text("次の授業 · \(time)").font(.caption.weight(.semibold)).monospacedDigit()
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

/// Add SignalAssets.xcassets to the same target before using the exact wordmark.
public struct MyTactWordmark: View {
    public init() {}
    public var body: some View {
        Image("BrandWordmark").resizable().scaledToFit().accessibilityLabel("my tact")
    }
}
