import Foundation

/// 東山キャンパスの生協食堂. Menus are the co-op's own signage posters (dish, kcal and price stay as printed);
/// opening hours come from the co-op's monthly calendar. Nothing is re-typed or estimated.
struct Cafeteria: Identifiable, Hashable {
    /// shop_id on the co-op signage site.
    let id: Int
    let name: String
    /// The shop's heading on nucoop.jp/shop/schedule_YYYYMM.html.
    let hoursName: String
    /// Its building in campus.json `places`, for the campus map.
    let place: String
    /// IBカフェ posts notices (e.g. how many soup curries are left) instead of a menu.
    var postsMenus = true

    static let all = [
        Cafeteria(id: 127, name: "北部食堂", hoursName: "北部食堂", place: "北部食堂～Polaris Dining～"),
        Cafeteria(id: 68, name: "フォレスト", hoursName: "ダイニングフォレスト", place: "ダイニングフォレスト"),
        Cafeteria(id: 100, name: "Mei-dining", hoursName: "南部食堂1階 Mei-dining", place: "南部食堂"),
        Cafeteria(id: 103, name: "彩～Sai～", hoursName: "南部食堂2階 彩〜Sai〜", place: "南部食堂"),
        Cafeteria(id: 138, name: "IBカフェ", hoursName: "IBカフェ", place: "IBカフェ(IB電子情報館)", postsMenus: false),
    ]
}

struct CafeteriaMenu {
    struct Day: Hashable {
        let index: Int
        /// As the co-op prints it, e.g. "12／7".
        let label: String
    }

    let days: [Day]
    /// Small posters for the list; `CafeteriaClient.fullSize` gives the zoomable version.
    let posters: [URL]
}

enum CafeteriaClient {
    enum OpeningStatus { case open, closingSoon, closed }

    /// Co-op dates and hours are Japan time.
    static let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Asia/Tokyo")!
        return calendar
    }()

    private static let signage = URL(string: "https://signage.univcoop-tokai.net/smt_menu_ants2/")!

    static func menu(for cafeteria: Cafeteria, day: Int) async throws -> CafeteriaMenu {
        // index.php starts the PHP session (cookie kept by URLSession.shared) that view_list.php requires.
        _ = try await load(URLRequest(url: URL(string: "index.php?uv=15", relativeTo: signage)!))
        var request = URLRequest(url: URL(string: "view_list.php?uv=15&current_day=\(day)&current_page=no_page",
                                          relativeTo: signage)!)
        request.httpMethod = "POST"
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        request.httpBody = Data("shop_id=\(cafeteria.id)&client_id=15".utf8)
        return parseMenu(try await load(request))
    }

    /// Opening hours by shop heading and day of month, e.g. ["北部食堂": [5: "11:00-14:00", 6: "休業"]].
    static func hours(year: Int, month: Int) async throws -> [String: [Int: String]] {
        let url = URL(string: String(format: "https://www.nucoop.jp/shop/schedule_%04d%02d.html", year, month))!
        return parseHours(try await load(URLRequest(url: url)))
    }

    static func fullSize(_ poster: URL) -> URL {
        URL(string: poster.absoluteString.replacingOccurrences(of: "s.png", with: "l.png")) ?? poster
    }

    static func parseMenu(_ html: String) -> CafeteriaMenu {
        let days = html.matches(of: try! Regex(#"current_day=(\d+)&current_page=no_page">([^<]+)</a>"#)).compactMap {
            match -> CafeteriaMenu.Day? in
            guard let index = match.output[1].substring.flatMap({ Int($0) }),
                  let label = match.output[2].substring else { return nil }
            return CafeteriaMenu.Day(index: index, label: label.trimmingCharacters(in: .whitespaces))
        }
        // The page links posters over http; the same path is served over https.
        let posters = html.matches(of: try! Regex(#"<img src="https?://(signage\.univcoop-tokai\.net/smt_menu_ants2/prog/images/[^"]+s\.png)""#))
            .compactMap { $0.output[1].substring.flatMap { URL(string: "https://\($0)") } }
        return CafeteriaMenu(days: days, posters: posters)
    }

    static func parseHours(_ html: String) -> [String: [Int: String]] {
        var result: [String: [Int: String]] = [:]
        for section in html.components(separatedBy: #"<h3 class="h3_title01 mb10">"#).dropFirst() {
            guard let end = section.range(of: "</h3>") else { continue }
            let name = section[..<end.lowerBound].trimmingCharacters(in: .whitespacesAndNewlines)
            var legend: [String: String] = [:]
            for match in section.matches(of: try! Regex(#"<dt[^>]*>\s*([^<\s]+)\s*</dt>\s*<dd>([^<]+)</dd>"#)) {
                if let symbol = match.output[1].substring, let text = match.output[2].substring {
                    legend[String(symbol)] = text.trimmingCharacters(in: .whitespacesAndNewlines)
                }
            }
            var days: [Int: String] = [:]
            for match in section.matches(of: try! Regex(#"<span class="num">(\d+)</span>\s*([^<\s]+)\s*</td>"#)) {
                if let day = match.output[1].substring.flatMap({ Int($0) }),
                   let symbol = match.output[2].substring, let hours = legend[String(symbol)] {
                    days[day] = hours
                }
            }
            result[name] = days
        }
        return result
    }

    /// The month and day of a co-op label ("12／7") in the year that keeps it closest to `now`.
    static func date(of label: String, now: Date = .now) -> DateComponents? {
        let parts = label.precomposedStringWithCompatibilityMapping.split(separator: "/").compactMap { Int($0) }
        guard parts.count == 2 else { return nil }
        let year = calendar.component(.year, from: now)
        let month = calendar.component(.month, from: now)
        // A January label seen in December belongs to next year, and the reverse.
        let offset = parts[0] < month - 6 ? 1 : parts[0] > month + 6 ? -1 : 0
        return DateComponents(year: year + offset, month: parts[0], day: parts[1])
    }

    static func today(now: Date = .now) -> DateComponents {
        let parts = calendar.dateComponents([.year, .month, .day], from: now)
        return DateComponents(year: parts.year, month: parts.month, day: parts.day)
    }

    /// Half-width month/day with the weekday: "12/7 (月)".
    static func label(of date: DateComponents) -> String? {
        guard let month = date.month, let day = date.day,
              let value = calendar.date(from: DateComponents(year: date.year, month: month, day: day)) else { return nil }
        return "\(month)/\(day) (\(["日", "月", "火", "水", "木", "金", "土"][calendar.component(.weekday, from: value) - 1]))"
    }

    /// Open, closing within 30 minutes, or closed at `date` for that day's hours text ("10:30-15:00/16:30-19:00",
    /// "休業"); nil when the text has no times (e.g. "無人対応").
    static func status(of hours: String, at date: Date) -> OpeningStatus? {
        // Text after ※ or （ is a note such as self-checkout times, not opening hours.
        let main = String(hours.precomposedStringWithCompatibilityMapping.prefix { $0 != "※" && $0 != "(" })
        let ranges = main.matches(of: try! Regex(#"(\d{1,2}):(\d{2})\s*[-~〜ー–]\s*(\d{1,2}):(\d{2})"#))
            .compactMap { match -> Range<Int>? in
                let numbers = (1...4).compactMap { match.output[$0].substring.flatMap { Int($0) } }
                guard numbers.count == 4 else { return nil }
                let start = numbers[0] * 60 + numbers[1], end = numbers[2] * 60 + numbers[3]
                return start < end ? start..<end : nil
            }
        guard !ranges.isEmpty else { return main.contains("休業") ? .closed : nil }
        let time = calendar.dateComponents([.hour, .minute], from: date)
        let minute = (time.hour ?? 0) * 60 + (time.minute ?? 0)
        guard let range = ranges.first(where: { $0.contains(minute) }) else { return .closed }
        return range.upperBound - minute <= 30 ? .closingSoon : .open
    }

    private static func load(_ request: URLRequest) async throws -> String {
        var request = request
        request.timeoutInterval = 20
        let (data, response) = try await URLSession.shared.data(for: request)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw URLError(.badServerResponse) }
        return String(decoding: data, as: UTF8.self)
    }
}
