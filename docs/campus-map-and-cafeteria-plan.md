# my tact — Campus map, directions and cafeteria plan

Status: plan only, not implemented yet. Based on `my_tact_app_requirements.md`.

## Scope

| Feature | When | Core |
| --- | --- | --- |
| Classroom location + campus map | Now | Room → building + floor, building shown on an in-app map from official coordinates |
| External directions | Now | Open the building in Apple Maps (walking directions); Google Maps if installed |
| Cafeteria menus + opening hours | Now | Per-cafeteria official menu posters shown as-is, plus daily opening hours |
| Course reviews | Later | Needs a server |
| Grades / GPA | Later | Needs the grade site integration and GPA rules confirmed |

## Sources

| What | Link | Format |
| --- | --- | --- |
| Campus map page | https://www.nagoya-u.ac.jp/contact/map.html | HTML |
| Interactive campus map | https://www.nagoya-u.ac.jp/extra/map/index.html | Google Maps page |
| Building data | https://www.nagoya-u.ac.jp/extra/map/a_js/map_data.csv | CSV, 244 rows |
| Campus overview image | https://www.nagoya-u.ac.jp/upload_images/20210621_map.jpg | JPEG 1400×671 |
| Other campus maps | https://web-honbu.jimu.nagoya-u.ac.jp/fmd/06other/shisetukanribu/various_map.html | HTML |
| Cafeteria menus (co-op signage) | https://signage.univcoop-tokai.net/smt_menu_ants2/index.php?uv=15 | HTML + PNG posters |
| Shop/cafeteria hours | https://www.nucoop.jp/shop/schedule_202612.html (`schedule_YYYYMM.html`) | HTML calendar |

Building CSV columns used: id, grid cell, building number, name, latitude, longitude. Examples:

```
53,C3,1,IB電子情報館,,35.1550594,136.9658889,...
42,B4,1,全学教育棟本館,,35.15443109,136.9622559,...
```

The CSV covers Higashiyama and other campuses (e.g. Tsurumai).

## A. Classroom location + campus map (coordinates)

1. **Building table.** Bundle a JSON generated from `map_data.csv`: building id, name, grid cell (e.g. `C3-1`), latitude, longitude. Only rows with a name and coordinates are kept.
2. **Room table.** Separate bundled JSON: room code → building id + floor (e.g. `IB015` → IB電子情報館). The app already stores a free-text room per class slot (教室の登録); match on that after light normalization (full-width → half-width, spaces removed).
3. **Floor.** Comes only from the room table. If unknown, show 「階: 不明」; never derive it by guessing.
4. **Map view.** In-app Apple MapKit map centered on the building's coordinates, with that building highlighted by a marker and label. Building name, grid cell and marker all come from the same building id, so they always match. The campus overview image can be an optional secondary view.
5. **Entry points.** Tapping a class with a room on the 時間割 grid opens a Location sheet (room, building, floor, grid cell, map). The 教室の登録 sheet gets a 「地図で見る」 row.
6. **Unknown room / building.** Show 「位置情報が未登録です」 with no marker. No guessing.

### Done when

- A registered room shows the correct building name and floor.
- The building named in the sheet is the one highlighted on the map.
- An unregistered room shows the unregistered state, not a guessed location.

## B. External directions (Apple Maps)

1. **Button.** 「経路を表示」 in the Location sheet, shown only when the building has coordinates.
2. **Apple Maps.** `MKMapItem(location:)` named after the building, opened with `openInMaps(launchOptions: [MKLaunchOptionsDirectionsModeKey: MKLaunchOptionsDirectionsModeWalking])`. Walking directions from the current location, no extra permissions in my tact.
3. **Google Maps (optional).** If installed (`comgooglemaps://` in `LSApplicationQueriesSchemes`), offer it as a second choice: `comgooglemaps://?daddr=LAT,LNG&directionsmode=walking`.
4. **No coordinates.** Button hidden; the unregistered message from A6 applies.

### Done when

- Tapping 「経路を表示」 opens Apple Maps with walking directions to the same building that is highlighted in the app.

## C. Cafeteria menus (posters as-is) + opening hours

1. **Cafeteria picker.** 北部食堂 (Polaris Dining, shop_id 127), フォレスト (68), Mei-dining (100), 彩～Sai～ (103), 医学部食堂 (105), IBカフェ (138).
2. **Date picker.** Today and up to 4 more business days, exactly as the co-op lists them (`current_day=0…4`). The selected date is always visible.
3. **Menu.** Show the co-op's official poster images as they are, zoomable, one per page, swipe between them. Calories and prices are read off the official poster, so menu ↔ kcal stay paired by the source and nothing is re-typed.
   - Fetch flow: GET `index.php?uv=15` (starts a `PHPSESSID` session) → POST `view_list.php?uv=15&current_day=N&current_page=no_page` with `shop_id` and `client_id=15` → poster URLs `…/prog/images/0000000015/image/…/NNNNs.png` (thumbnail) and `…l.png` (full size, 1080×1920).
4. **Opening hours.** Parse `nucoop.jp/shop/schedule_YYYYMM.html` (calendar with ◎ / △ / ※ / × and a legend) and show the selected cafeteria's hours for the selected date, e.g. 北部食堂 weekdays 「10:30–15:00 / 16:30–19:00」, Saturday 「11:00–14:00」, or 「休業」.
5. **Missing data.** 「メニュー情報なし」 / 「営業時間情報なし」. Never invented. The last successful load per cafeteria and day is cached for offline use.
6. **Placement.** New 4th tab 「学食」.

### Done when

- Switching cafeterias shows that cafeteria's posters and hours.
- The date the menu belongs to is always shown.
- Missing information is labelled as missing.

## Later (not in this change)

- **Course reviews:** writing and reading reviews; needs a server for storage.
- **Grades / GPA:** grade site integration, per-course grades, term and cumulative GPA, target GPA and simulation; first confirm how to get the data and the university's GPA rules.

## Open questions

1. **Room list (main gap).** The CSV lists buildings, not rooms. Is there a source for room → building + floor (syllabus, faculty room lists)? Fallback: start with the rooms in the user's own timetable and add more over time.
2. **Campus scope.** Higashiyama first, or Tsurumai/Daiko too?
3. **Usage terms.** The CSV and co-op images are public, but no explicit reuse policy was found. Fine for personal use; ask the university / co-op before an App Store release.
4. **Tab placement.** OK with 「学食」 as a 4th tab?
