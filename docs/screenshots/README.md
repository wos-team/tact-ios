# Documentation visuals

These PNGs are **native component previews**, not screenshots captured from a running iPhone or iOS Simulator. They use the repository's SwiftUI components and fictional coursework. System chrome and the tab/navigation bars are intentionally outside the previews.

| File | Source |
| --- | --- |
| `assignments.png` | `MyTactAssignmentCard`, `MyTactPendingCount`, `MyTactWordmark`, and `MyTactSyncStatus` from `Shared/MyTactDesign.swift`, arranged in a documentation wrapper. |
| `timetable.png` | Grid and cell methods from `App/WeeklyTimetableView.swift`, without the iOS navigation/sheet wrapper. |
| `widget.png` | The large `WidgetCard` and `TimetableWidget` from `Shared/`, with a fictional snapshot and summaries. |

## Reproduce

On macOS 15+ with an Xcode toolchain supporting the current sources, run from the repository root:

```sh
python3 docs/screenshots/render.py
```

The renderer builds temporary macOS copies of the native components. It substitutes AppKit color/font/image APIs for UIKit equivalents, expands the widget text-scale environment key without a macro, uses the existing wordmark PNG, and supplies explicit sample fixtures and a fixed display date in `PreviewContent.swift`. Native font metrics can differ from iOS. App source files are not modified.

The renderer makes no network requests, authenticates no account, and does not load the session, coursework store, saved room choices, or summary cache. Names of courses, tasks, deadlines, summaries, and the weekly schedule are invented for these previews. Classroom codes are illustrative locations, not a student's actual rooms. Every image visibly identifies itself as a fictional-data preview.

## Replacing with device screenshots

When simulator or device access is available, replace these with captures from a fresh installation populated only with synthetic fixtures. Capture the assignment list, timetable, and widget settings preview, and update the main README captions to describe the real captures.

Before committing any capture, inspect it at full resolution. Exclude names, email addresses, student/account IDs, avatars, real course enrollments or schedules, private coursework and attachments, sign-in pages, QR codes, tokens, notification banners, and personal location indicators. Use synthetic data at the source rather than relying on blur. Capture only the app or simulated device, without surrounding desktop windows. Strip metadata and inspect the final exported images again.
