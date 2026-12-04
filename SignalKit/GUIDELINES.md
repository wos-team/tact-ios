# Signal · Design rules

## Layout

- Content inset: 20 pt. Rhythm: 4, 8, 12, 16, 20, 24, 32, 48 pt.
- Assignment rows stay flat, separated by a fine rule. Avoid wrapping every item in a floating card.
- The pending count is the primary visual anchor on the assignment screen. The next-class panel follows the task list.
- Timetable cells use soft blue fills. Label the selected day and the next/current class; color is supplementary.
- Cards use an 18 pt radius; controls use 14 pt. Widget outer corners belong to the system.
- Interactive targets are at least 44 × 44 pt. A compact Figma specimen is not a substitute for hit-area testing in the app.

## Color and meaning

| Role | Light | Dark |
| --- | --- | --- |
| Canvas | `#F5F6FA` | `#10162B` |
| Surface | `#FFFFFF` | `#19213A` |
| Primary text | `#18254B` | `#F5F7FF` |
| Secondary text | `#596581` | `#B8C1DC` |
| Action | `#254DE4` | `#B6C8FF` |
| Selected surface | `#E4E9FB` | `#293D72` |

Brand blue is a constant identity color. Action blue adapts in dark mode for contrast. The branded widget face uses white on brand blue. Amber means due today or a recoverable sync problem, red means an urgent deadline or required reconnection, and green means a successful connection. Accompany each semantic color with words.

## Assignment rows

Show the type symbol, title, course/type, absolute deadline, and urgency label. A quiz must be labeled 小テスト and use its own symbol in native code. The Figma task-row icon can be swapped to the matching symbol during integration.

Rows open the supported detail view or TACT destination. They are not local submission controls. Keep the existing app's urgency threshold: within three hours. Absolute deadlines remain visible alongside relative wording. Overdue, due today, and ordinary upcoming work are distinct states.

Let long course names wrap. At accessibility sizes, move metadata into a vertical layout. Never shrink task titles to preserve density. Counts are plain numbers for assistive technology, even when visually padded with a leading zero.

## Widgets

Small: nearest deadline, task title, freshness. Medium: nearest deadline/task and next-class strip. Large: room for another task plus next-class time and room. The app remains the place to read all items.

Always show the last **successful** sync. Do not advertise a live connection or a fixed refresh interval; iOS schedules WidgetKit updates. Keep useful cached tasks after failures, label partial results, and provide a route to reconnect in the app.

Widget family dimensions in Figma are illustrative. Use system container backgrounds and margins when implementing. Validate tinted/accented widgets and do not rely on a specific blue surviving those appearances. Increase content space or reduce row count before reducing legibility.

## State copy

| State | Japanese copy |
| --- | --- |
| Initial connection | 課題と時間割を、ひと目で。 / TACTに接続 |
| Loading | 課題・小テストを取得中 |
| Successful empty list | 未提出の項目はありません |
| Cached / offline | 保存済みの内容を表示しています |
| Partial sync | 一部の講義を更新できませんでした |
| Expired session | TACTへの再接続が必要です |
| Missing room | 教室未登録 |
| No classes today | 今日の授業はありません |

Do not display a successful empty state when any course failed to sync. Preserve the distinction between the academic timetable and the device's calendar. Dates in the specimens assume 4 December 2026, 12:30 JST.

## Logo

Use the supplied outlines. The colon is part of the identity; do not substitute a different font or an ordinary typed colon in the finished logo asset. Minimum standalone signature size: 16 pt; prefer 24 pt or above. Keep clear space of at least a quarter of the mark's height. Do not distort, tilt, add effects, or include text in the app icon.

## Native review

During adoption, review long Japanese titles, all supported Dynamic Type sizes, VoiceOver order, keyboard focus where applicable, overlapping lessons, unknown rooms, partial sync, expired sessions, and both themes. Respect Reduce Motion. The kit does not introduce new notification behavior or new account data flows.
