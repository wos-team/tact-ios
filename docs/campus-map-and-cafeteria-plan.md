# my tact — Classroom location and cafeteria

Status: implemented (2026-12-05). Based on `my_tact_app_requirements.md`.

## Scope

| Feature | When | State |
| --- | --- | --- |
| Classroom → building + campus map | Now | Done. Floors later (user is collecting the documents). |
| 生活 tab → 学食 (menus, kcal, hours, date) | Now | Done. |
| 生活 tab → キャンパスマップ (search by name, other name or room) | Now | Done. |
| Walking directions | Now | Done: 「経路を表示」 opens Apple Maps walking directions from the current location. |
| Course reviews | Later | Needs a server. |
| Grades / GPA | Later | Needs the grade-site integration and GPA rules. |

## A. Classroom → building + map

- `App/campus.json`: `places` (name, campus-map grid cell, latitude/longitude from the university's
  `map_data.csv`) and room-name rules (prefix → place id) from the user's legend. 東山キャンパス only.
- `App/Campus.swift`: folds width/case/spaces, then the longest matching prefix wins (`IB南…` beats `IB…`).
  No rule → 「位置情報が未登録です」. Nothing is guessed.
- `App/TimetableEditor.swift`: the typed rooms' buildings sit in their own card under the course card, each with
  「地図で見る」. Typing a room fills the touching periods of the same day (金2–3), not the course's other days.
- `App/CampusLocationView.swift`: building name, grid cell, 「経路を表示」, and a zoomable Apple Map with a marker.
  Name and marker come from the same entry, so they always match.
- `App/CampusMapView.swift` (生活 → キャンパスマップ): search over campus.json `places` (all 東山 rows of the
  university CSV) and their `aliases` (コモネ / Common Nexus / ComoNe, 図書館, ファミマ …); only the found place is
  marked. Hiragana/katakana, width, case and punctuation are ignored; exact > prefix > contains. A room code with a
  digit ("IB015") finds its building first.
- Map labels: the app sets its own `AppleLanguages` to `ja-JP` at launch (it ships Japanese only), so Apple Maps
  labels are Japanese whatever the phone's language.

Rules: SIS/C/S → 全学教育棟本館, A → 全学教育棟A館, 工1/工2/工3 → 工学部1/2/3号館, IB南 → IB電子情報館 南棟,
IB → IB電子情報館, 文 → 文学部本館, 1講–5講 → 情報学研究科棟, 経 → 経済学部.

### Adding data later

- **Floors:** add `"floor"` to room rules (exact room codes are just longer prefixes), then one row in
  `CampusLocationView`.
- **IB電子情報館 南棟:** the university CSV has one point for the whole IB building, so 南棟 has no
  coordinates yet and shows 「この建物の地図上の位置は登録されていません」; map search skips it until it has them.
  Add `latitude`/`longitude` to its `ib-south` place once known.

## C. 学食 (生活 tab)

- Tab order: 課題 · 時間割 · **生活** · 設定. 生活 is a list of cards: 学食情報, キャンパスマップ.
- Cafeteria and date are chips; the last cafeteria is remembered (`@AppStorage("cafeteriaID")`). Dates show as
  「12/7 (月)」.
- Status (Japan time, refreshed every minute): 営業中 (green), まもなく営業時間外 from 30 minutes before closing
  (yellow), 営業時間外 (red); today's hours in small text below, plus the selected date's hours when it is not today.
  Returning to the app on a later day reloads from the first menu date.
  Text after ※ or （ is a note, not hours; text without times (e.g. 無人対応) gets no status.
- IBカフェ posts notices (soup curry) instead of a menu, so its images are labelled as お知らせ.
- 「経路を表示」 on the right of the hours card opens Apple Maps walking directions to the cafeteria's building
  (`Cafeteria.place` → campus.json `places`).
- Cafeterias (東山): 北部食堂 127, フォレスト 68, Mei-dining 100, 彩～Sai～ 103, IBカフェ 138 (co-op signage `shop_id`).
- **Menus:** GET `signage.univcoop-tokai.net/smt_menu_ants2/index.php?uv=15` (starts the PHP session, required),
  then POST `view_list.php?uv=15&current_day=N&current_page=no_page` with `shop_id` and `client_id=15`.
  Dates are read per cafeteria as printed (e.g. 「12／7」; closed days are skipped). Posters are shown as-is,
  so dish, kcal and price stay paired by the source. Thumbnail `…s.png` in the list, `…l.png` when zoomed.
- **Hours:** `nucoop.jp/shop/schedule_YYYYMM.html`; each shop's `<h3>` heading, day cells (◎/△/×) and its own legend.
  Shown for the selected menu date (today when the cafeteria lists no dates).
- **Missing data:** 「メニュー情報なし」, 「営業時間情報なし」, load errors with 再読み込み. Nothing is invented.
- **ATS:** the signage server only offers TLS 1.2 ciphers without forward secrecy, so `Configuration/TACT.plist`
  exempts that one host from the forward-secrecy requirement (HTTPS and certificate checks stay on).

## Checks

```bash
swiftc -o /tmp/parser-checks App/Cafeteria.swift App/Campus.swift Shared/Timetable.swift Shared/Assignments.swift Shared/AssignmentSummaries.swift Shared/TACTClient.swift Tests/ParserChecks/Stubs.swift Tests/ParserChecks/main.swift && /tmp/parser-checks
```

Fixtures in `Tests/ParserChecks/Fixtures/` are the co-op pages saved on 2026-12-05. The same run checks quarters,
the session-expired rule, and a TACT sync (assignment and quiz submission status, an expired session, a failed
quiz page) against a fake TACT.

## Known limits

- Both co-op sites are undocumented HTML; a redesign breaks parsing (the page then shows the missing/error states).
- Poster text is an image, so VoiceOver cannot read dishes or kcal.
- Usage terms for the co-op images and the university CSV are unclear; ask before an App Store release.
