// Self-check for the cafeteria parsers, room rules, quarters, sign-in rule and TACT sync, with pages saved on 2026-12-05
// and a fake TACT. Run from the repo root:
//   swiftc -o /tmp/parser-checks App/Cafeteria.swift App/Campus.swift Shared/Timetable.swift Shared/Assignments.swift \
//     Shared/AssignmentSummaries.swift Shared/TACTClient.swift Tests/ParserChecks/Stubs.swift Tests/ParserChecks/main.swift \
//     && /tmp/parser-checks
import Foundation

let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
func fixture(_ name: String) -> String {
    try! String(contentsOf: root.appendingPathComponent("Fixtures/\(name)"), encoding: .utf8)
}
func check(_ condition: Bool, _ message: String) {
    if !condition { print("FAIL: \(message)"); exit(1) }
}

// Opening hours: every listed cafeteria has a calendar, and symbols resolve through the shop's own legend.
let hours = CafeteriaClient.parseHours(fixture("schedule_202612.html"))
for cafeteria in Cafeteria.all {
    check(hours[cafeteria.hoursName]?.isEmpty == false, "no hours for \(cafeteria.hoursName)")
}
check(hours["北部食堂"]?[4] == "10:30-15:00/16:30-19:00", "北部食堂 weekday")
check(hours["北部食堂"]?[5] == "11:00-14:00", "北部食堂 Saturday")
check(hours["北部食堂"]?[6] == "休業", "北部食堂 Sunday")
check(hours["Hot Stand Polaris"]?[1]?.hasPrefix("休業") == true, "a shop with its own legend")

// Menu list: dates as printed and https poster links.
let menu = CafeteriaClient.parseMenu(fixture("view_list_mei-dining.html"))
check(menu.days.map(\.label) == ["12／7", "12／8", "12／9", "12／10", "12／11"], "menu days \(menu.days)")
check(menu.days.map(\.index) == [0, 1, 2, 3, 4], "menu day indexes")
check(menu.posters.count == 2 && menu.posters.allSatisfy { $0.scheme == "https" }, "posters \(menu.posters)")
check(CafeteriaClient.fullSize(menu.posters[0]).lastPathComponent == "0000032607l.png", "full-size poster")

// Menu dates across the new year.
let december = DateComponents(calendar: Calendar(identifier: .gregorian), year: 2026, month: 12, day: 28).date!
check(CafeteriaClient.date(of: "1／5", now: december) == DateComponents(year: 2027, month: 1, day: 5), "January label in December")
check(CafeteriaClient.date(of: "12／7", now: december) == DateComponents(year: 2026, month: 12, day: 7), "same month")

// Date chips: half-width month/day with the weekday.
check(CafeteriaClient.label(of: DateComponents(year: 2026, month: 12, day: 7)) == "12/7 (月)", "date label")
check(CafeteriaClient.label(of: DateComponents(year: 2026, month: 12, day: 5)) == "12/5 (土)", "Saturday label")

// Open status in Japan time: 30 minutes before closing is "closing soon"; notes after ※ are not hours.
func at(_ hour: Int, _ minute: Int) -> Date {
    AcademicDay.calendar.date(from: DateComponents(year: 2026, month: 12, day: 7, hour: hour, minute: minute))!
}
let north = "10:30-15:00/16:30-19:00"
check(CafeteriaClient.status(of: north, at: at(10, 29)) == .closed, "before opening")
check(CafeteriaClient.status(of: north, at: at(10, 30)) == .open, "opening minute")
check(CafeteriaClient.status(of: north, at: at(14, 29)) == .open, "31 minutes left")
check(CafeteriaClient.status(of: north, at: at(14, 30)) == .closingSoon, "30 minutes left")
check(CafeteriaClient.status(of: north, at: at(15, 0)) == .closed, "midday break")
check(CafeteriaClient.status(of: north, at: at(18, 45)) == .closingSoon, "evening closing soon")
check(CafeteriaClient.status(of: "休業", at: at(12, 0)) == .closed, "closed day")
check(CafeteriaClient.status(of: "休業（リュケイオン研究棟の工事の為）", at: at(12, 0)) == .closed, "closed with reason")
check(CafeteriaClient.status(of: "無人対応", at: at(12, 0)) == nil, "no times")
check(CafeteriaClient.status(of: "10:00ｰ15:00", at: at(12, 0)) == .open, "half-width katakana dash")
check(CafeteriaClient.status(of: "8:00-13:15※11:15以前はセルフレジのみ", at: at(13, 0)) == .closingSoon, "note ignored")

// Room rules: longest prefix wins, width and case are folded, unknown rooms stay unregistered.
let campus = try! JSONDecoder().decode(Campus.self,
                                      from: Data(contentsOf: root.appendingPathComponent("../../App/campus.json")))
func building(_ room: String) -> String? { campus.building(forRoom: room)?.name }
check(building("IB015") == "IB電子情報館", "IB")
check(building("ＩＢ南 012") == "IB電子情報館 南棟", "IB南 beats IB, full-width folded")
check(building("ib南012") == "IB電子情報館 南棟", "lower case")
check(building("SIS2") == "全学教育棟本館", "SIS")
check(building("C20") == "全学教育棟本館" && building("S11") == "全学教育棟本館", "C and S")
check(building("A31") == "全学教育棟A館", "A")
check(building("工232") == "工学部2号館" && building("工１２１") == "工学部1号館", "工 by first digit")
check(building("文131") == "文学部本館" && building("経11") == "経済学部・経済学研究科(法・経本館共用館)", "文 and 経")
check(building("3講") == "情報学研究科棟", "講")
check(building("工5号館") == nil && building("理1") == nil && building("") == nil, "unregistered rooms")
check(campus.places(matching: "ib015").first?.name == "IB電子情報館", "room code finds its building first")
check(campus.places(matching: "ib015").filter { $0.name == "IB電子情報館" }.count == 1, "room code building listed once")
check(!campus.places(matching: "南棟").contains { $0.id == "ib-south" } && campus.places(matching: "ib南012").isEmpty,
      "a building without coordinates is not offered on the map")
check(campus.places(matching: "図書館").contains { $0.name == "附属図書館(中央図書館)" }, "name search")
check(campus.places(matching: "Common").first?.name == "Common Nexus (ComoNe)", "letters only: no room rule")
check(campus.places(matching: " ").isEmpty, "blank query")
for name in ["コモネ", "こもね", "Common Nexus", "comone"] {
    check(campus.places(matching: name).first?.name == "Common Nexus (ComoNe)", "alias \(name)")
}
for name in ["TOIC", "toic", "TOIC Nagoya", "Tokai Open Innovation"] {
    check(campus.places(matching: name).first?.name == "Tokai Open Innovation Complex NAGOYA", "alias \(name)")
}
check(campus.places(matching: "赤崎").first?.name == "赤﨑記念研究館", "赤崎 finds 赤﨑")
check(campus.places(matching: "ファミマ").count == 2, "ファミマ")
check(campus.places(matching: "北部食堂").first?.name == "北部食堂～Polaris Dining～", "exact alias ranks first")
for cafeteria in Cafeteria.all {
    check(campus.places.contains { $0.name == cafeteria.place && $0.latitude != nil }, "map place for \(cafeteria.name)")
}
for rule in campus.rooms {
    check(campus.places.contains { $0.id == rule.building }, "rule \(rule.prefix) points to a missing place")
}

// Quarters: 2026 uses the published calendar; other years estimate by month instead of hiding quarter classes.
func japan(_ year: Int, _ month: Int, _ day: Int) -> Date {
    AcademicDay.calendar.date(from: DateComponents(year: year, month: month, day: day, hour: 12))!
}
check(AcademicDay(on: japan(2026, 10, 5)).quarter == 1 && AcademicDay(on: japan(2026, 12, 5)).quarter == 2, "2026 fall")
check(AcademicDay(on: japan(2027, 5, 10)).quarter == 1 && AcademicDay(on: japan(2027, 7, 1)).quarter == 2, "2027 spring")
check(AcademicDay(on: japan(2027, 11, 1)).quarter == 1 && AcademicDay(on: japan(2028, 1, 15)).quarter == 2, "2027 fall")
check(AcademicDay(on: japan(2028, 1, 15)).year == 2027, "January is the previous academic year")
check([japan(2027, 5, 10), japan(2027, 7, 1), japan(2027, 11, 1), japan(2028, 1, 15)].map { TimetableTerm.current(at: $0).index }
      == [1, 2, 3, 4], "terms")

// Sign-in rule shared by sync, assignment details and the widget download.
func response(_ status: Int, location: String? = nil) -> HTTPURLResponse {
    HTTPURLResponse(url: URL(string: "https://tact.ac.thers.ac.jp/direct/site.json")!, statusCode: status,
                    httpVersion: nil, headerFields: location.map { ["Location": $0] })!
}
check(TACTClient.needsSignIn(response(401)), "401")
check(TACTClient.needsSignIn(response(302, location: "/portal/login?x=1")), "relative login redirect")
check(TACTClient.needsSignIn(response(302, location: "https://tact.ac.thers.ac.jp/Shibboleth.sso/Login")), "THERS redirect")
check(!TACTClient.needsSignIn(response(302, location: "/portal/site/abc")), "other redirect")
check(!TACTClient.needsSignIn(response(403)) && !TACTClient.needsSignIn(response(200)), "403 and 200")

// Sync against a fake TACT: assignment and quiz submission status, an expired session, and a failed quiz page.
typealias Page = (status: Int, body: String, location: String?)
func fakeTACT(_ pages: [String: Page]) -> TACTClient.Transport {
    { request in
        let url = request.url!
        let page = pages[url.path + (url.query.map { "?" + $0 } ?? "")] ?? (404, "", nil)
        let response = HTTPURLResponse(url: url, statusCode: page.status, httpVersion: nil,
                                       headerFields: page.location.map { ["Location": $0] })!
        return (Data(page.body.utf8), response)
    }
}
let cookie = HTTPCookie(properties: [.domain: TACTClient.host, .path: "/", .name: "JSESSIONID", .value: "test"])!
let session = TACTSession(cookies: [SessionCookie(cookie)])
let due = Int(Date().addingTimeInterval(7 * 86_400).timeIntervalSince1970)
var tact: [String: Page] = [
    "/direct/session/current.json": (200, #"{"userEid": "student1"}"#, nil),
    "/direct/site.json?_limit=500": (200, #"""
        {"site_collection": [{"id": "s1", "title": "線形代数 (2027年度春1期/月2)", "type": "course",
          "sitePages": [{"tools": [{"toolId": "sakai.samigo", "placementId": "p1"}]}]}]}
        """#, nil),
    "/portal/favorites/list": (200, #"{"favoriteSiteIds": []}"#, nil),
    "/direct/assignment/site/s1.json?_limit=0": (200, """
        {"assignment_collection": [
          {"id": "a1", "title": "Report 1", "context": "s1", "dueTime": {"epochSecond": \(due)}, "submissions": [{"dateSubmitted": ""}]},
          {"id": "a2", "title": "Report 2", "context": "s1", "dueTime": {"epochSecond": \(due)}, "submissions": [{"dateSubmitted": "2026-12-01"}]}]}
        """, nil),
    "/direct/sam_pub/context/s1.json": (200, """
        {"sam_pub_collection": [{"publishedAssessmentId": 11, "title": "小テスト1", "dueDate": \(due * 1000)},
                                {"publishedAssessmentId": "12", "title": "小テスト2", "dueDate": \(due * 1000)}]}
        """, nil),
    "/portal/tool/p1": (200, """
        <html><body><form id="selectIndexForm"><table id="selectIndexForm:reviewTable"><tr><th>名前</th></tr>
        <tr><td><a href="#" onclick="return review({'publishedId':'11'})">小テスト1</a></td></tr></table></form></body></html>
        """, nil),
]
let empty = Snapshot(sessionID: session.id, syncedAt: .now, assignments: [])
let synced = try! await TACTClient.fetch(using: session, started: .now, previous: empty, transport: fakeTACT(tact))
func submitted(_ snapshot: Snapshot) -> [String: Bool] {
    Dictionary(uniqueKeysWithValues: snapshot.assignments.map { ($0.id, $0.submitted) })
}
check(submitted(synced) == ["a1": false, "a2": true, "quiz:s1:11": true, "quiz:s1:12": false], "sync \(submitted(synced))")
check(synced.failedCourseCount == 0, "no failed course")
check(synced.summaryAccount == AssignmentSummaryStore.digest(Data("student1".utf8)), "summary account")
let linearAlgebra = synced.timetable?.first
check(linearAlgebra?.quarter == 1 && AcademicDay(on: japan(2027, 5, 10)).isCurrentTerm(linearAlgebra!), "quarter class in 2027")

var failedQuizPage = tact
failedQuizPage["/portal/tool/p1"] = (500, "", nil)
let partial = try! await TACTClient.fetch(using: session, started: .now, previous: synced, transport: fakeTACT(failedQuizPage))
check(submitted(partial) == ["a1": false, "a2": true, "quiz:s1:11": true, "quiz:s1:12": false], "keeps known status \(submitted(partial))")
check(partial.failedCourseCount == 1, "course marked partial")

var expired = tact
for path in expired.keys { expired[path] = (302, "", "/portal/login") }
do {
    _ = try await TACTClient.fetch(using: session, started: .now, previous: synced, transport: fakeTACT(expired))
    check(false, "expired session synced")
} catch TACTError.signInRequired {
} catch {
    check(false, "expired session: \(error)")
}

print("All parser checks passed.")
