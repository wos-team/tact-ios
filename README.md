<p align="center">
  <img src="App/Assets.xcassets/AppIcon.appiconset/AppIcon.png" alt="my tact app icon" width="96">
</p>

# my tact

**Assignments, quizzes, and your timetable, at a glance.**

[![Play the 25-second my tact demo in Japanese](docs/demo/thumbnail.jpg)](https://cdn.jsdelivr.net/gh/wos-team/tact-ios@main/docs/demo/my-tact-demo.mp4)
<!-- GitHub's own file page won't play the video (it only offers a download), so the link goes through jsDelivr, which serves it as video/mp4. -->

my tact is an iPhone app for Nagoya University's **TACT** learning platform. It brings upcoming coursework and class schedules into a compact Japanese interface and Home Screen widgets, with classroom lookup and campus-life information for Higashiyama Campus.

This repository contains the SwiftUI app and its WidgetKit extension. It connects directly to TACT using your university sign-in session; no separate my tact account or backend is required.

## A look inside

The images below are **native SwiftUI component previews with entirely fictional data**, rendered for documentation. They are not device screenshots: the surrounding iOS navigation and system chrome are omitted. No user account, real coursework, personal timetable, or authentication information was used. See [preview generation and screenshot privacy](docs/screenshots/README.md).

| Assignments · 課題 | Timetable · 時間割 | Widget preview · ウィジェット |
| --- | --- | --- |
| <img src="docs/screenshots/assignments.png" alt="Sample assignment list with pending count, deadlines, quiz label, summary, and sync status" width="270"> | <img src="docs/screenshots/timetable.png" alt="Fictional Monday-to-Friday timetable with course colors and classroom codes" width="270"> | <img src="docs/screenshots/widget.png" alt="Native large widget preview with fictional deadlines, summaries, and today's timetable" width="270"> |
| See what is due next and whether the list is up to date. | See the week and register classrooms and course colors. | Check deadlines and classes without opening the app. |

## What the app does

### Coursework

- **課題** combines assignments and quizzes, sorted by deadline, with an outstanding-item count and urgency labels. Items due within three hours receive an urgent label.
- **提出済み** and **期限切れ** separate submitted and closed coursework from the active list. The sync keeps a recent archive window of 60 days; this is not a complete academic history.
- Assignment details show TACT's instructions and attachments. On supported devices, Apple Intelligence summarizes the instructions and readable PDF content on the device. Quizzes are listed separately by type and are excluded from summarization.
- Pull down on the assignment list, or choose **設定 → 今すぐ更新**, to sync. Failed updates retain the last saved coursework and its last successful sync time. Partial sync and expired-session states are shown explicitly.

Submission status comes from TACT. Draft or in-progress quiz attempts remain outstanding. Complete submissions and quiz attempts in TACT.

### Timetable and classrooms

The **時間割** tab builds the weekly grid from the year, term, weekday, and period encoded in TACT course-site names. Use **学期切替** to change the displayed year or quarter.

Tap a class to enter a classroom and choose one of six course colors. Manual edits save automatically and appear in widgets; a room entered for a consecutive multi-period class is propagated to its adjacent slots on the same day.

**教室の登録・スクショ取り込み** can read classrooms from a **すごい時間割** screenshot containing the full Monday–Friday, periods 1–5 grid. Vision performs text recognition; Apple Intelligence can refine candidates when available. Review the proposed matches before registering them.

Recognized classroom prefixes, such as `IB`, `工2`, and `SIS`, identify a building. **地図で見る** opens its campus location, and **経路を表示** opens walking directions in Apple Maps. Unknown classrooms are shown as unregistered rather than assigned a guessed location.

### Home Screen widgets

| Size | Content |
| --- | --- |
| Small | The next outstanding item and sync status. |
| Medium | Up to three upcoming items and today's timetable. |
| Large | Upcoming items with summaries or instruction excerpts, plus today's timetable. |
| Extra large | A wider summary layout, where the system makes this family available. |
| Extra large portrait | An additional layout declared for iOS 27+, where available. |

Available widget sizes depend on the OS and device. In **設定 → ウィジェット**, preview small, medium, and large layouts, choose the widget text size, and inspect the most recent background-sync result. The settings preview may use the coming week's busiest class day to demonstrate the timetable; the installed widget uses the current day.

The widget requests background sync roughly every **20 minutes**. WidgetKit and iOS decide when it actually runs, so this is not a guaranteed refresh interval. When reconnection is required, open the app and reconnect to TACT.

### Campus life

The **生活** tab includes:

- **学食情報**: choose a cafeteria and menu date, view the Nagoya University Co-op's original menu posters, enlarge a poster, and check published hours. Status changes to “closing soon” within 30 minutes of closing. The app remembers the last cafeteria; IB Café displays Co-op notices instead of menus.
- **キャンパスマップ**: search Higashiyama Campus by building name, alias, facility, or classroom code, then open walking directions in Apple Maps. Search normalizes hiragana/katakana, full-/half-width characters, and letter case. Examples include `IB015`, `コモネ`, `Common Nexus`, and `ファミマ`.

Building coordinates, aliases, and classroom-prefix rules live in [App/campus.json](App/campus.json). See the [campus and cafeteria implementation notes](docs/campus-map-and-cafeteria-plan.md) for data sources and maintenance details.

## Getting started

1. Build and run the app using the instructions below.
2. Tap **TACTに接続** and complete the university's TACT/THERS sign-in in the embedded browser, including MFA if requested.
3. Wait for the first sync. The app then guides you through adding a widget: long-press the Home Screen, open the widget gallery, search for **my tact**, and choose a size. Return to the app to confirm installation.
4. Open **時間割** to register classrooms manually or import a timetable screenshot. Explore **生活** for cafeteria information and the campus map.

An active university TACT account is required for personal coursework and timetable syncing. Campus-life pages do not require a TACT session.

## Build and run

### Requirements

- macOS with Xcode and an iOS SDK capable of compiling the current sources. The code imports `FoundationModels` and references iOS 27 widget APIs; **Xcode 27 or newer is the straightforward build choice**.
- An iPhone running **iOS 17 or later** for the core app.
- For AI summaries and AI-assisted room recognition: **iOS 26 or later**, a supported device, and enabled, available **Apple Intelligence**. Core coursework, timetable, maps, and Vision-based screenshot recognition work without the language model.
- An Apple development team with matching App Group configuration for app and widget provisioning.
- [XcodeGen](https://github.com/yonaskolb/XcodeGen) only if regenerating the project. The generated Xcode project is already included.

### Xcode setup

1. Open [`TACT.xcodeproj`](TACT.xcodeproj).
2. Choose the **TACT** scheme and an iPhone destination.
3. Set your signing team for **both `TACT` and `TACTWidget`**. If necessary, use bundle identifiers registered to your team.
4. Enable the same App Group on both targets: `group.com.wosteam.tact-ios`.
5. Build and run. Use a real iPhone to verify university sign-in, Apple Intelligence availability, and widget background behavior.

To change the App Group, update both `TACT_APP_GROUP` in [`project.yml`](project.yml) and `TACTStore.group` in [`Shared/TACTClient.swift`](Shared/TACTClient.swift). Keep the group registered for both targets; the entitlements use the build setting.

If changing generated project settings, edit `project.yml` first, then regenerate:

```sh
xcodegen generate
```

For a simulator compile check, with simulator services available:

```sh
xcodebuild \
  -project TACT.xcodeproj \
  -scheme TACT \
  -configuration Debug \
  -sdk iphonesimulator \
  -destination 'generic/platform=iOS Simulator' \
  -derivedDataPath /tmp/my-tact-build \
  CODE_SIGNING_ALLOWED=NO build
```

No API key, server deployment, or environment file is needed.

## Data and privacy

University sign-in happens inside a `WKWebView`. The native TACT client reuses TACT-origin session cookies stored in the device Keychain; the browser retains its own university sign-in state. The app does not ask you to configure or store a password separately.

Coursework snapshots, classroom choices, course colors, and summary caches are stored locally and shared with the widget through the App Group. Session credentials are configured as device-only Keychain items; coursework and summary files use iOS file protection. Assignment text, PDF processing, room OCR, and Apple Intelligence summarization are processed on the device.

The app contacts TACT and the university authentication service for coursework, Nagoya University Co-op sites for menus and opening hours, and Apple's map services for maps and directions. There is no custom my tact server in this repository.

Widgets can show course names, assignment titles, rooms, and summary text on the Home Screen. Choose a layout appropriate for where your screen will be visible.

## Project structure

| Path | Purpose |
| --- | --- |
| [`App/`](App/) | SwiftUI tabs, sign-in, assignment details, summary worker, room editor/import, campus maps, cafeteria UI, and assets. |
| [`Shared/`](Shared/) | TACT client and storage, coursework/timetable models, summary cache, theme, and widget layouts used by both targets. |
| [`Widget/`](Widget/) | Widget configuration, timelines, and background downloads. |
| [`Configuration/`](Configuration/) | Info plists and shared App Group entitlements. |
| [`Tests/ParserChecks/`](Tests/ParserChecks/) | Command-line checks with saved Co-op HTML fixtures and a fake TACT transport. |
| [`SignalKit/`](SignalKit/) | Brand assets, design tokens, and the original design handoff. |
| [`docs/`](docs/) | Feature notes and privacy-safe documentation previews. |
| [`project.yml`](project.yml) | XcodeGen source for targets, signing defaults, and scheme configuration. |

## Verification

Run the existing parser/model checks from the repository root:

```sh
swiftc -o /tmp/my-tact-parser-checks \
  App/Cafeteria.swift App/Campus.swift \
  Shared/Timetable.swift Shared/Assignments.swift \
  Shared/AssignmentSummaries.swift Shared/TACTClient.swift \
  Tests/ParserChecks/Stubs.swift Tests/ParserChecks/main.swift
/tmp/my-tact-parser-checks
```

These checks exercise saved cafeteria pages, classroom lookup, timetable parsing and academic dates, submission handling, authentication redirects, and mocked TACT sync. They do not replace device verification.

Before releasing, verify university sign-in and MFA, reopening with a saved session, submission-state changes after sync, session-expiry recovery, cached/partial-sync messages, room import and widget updates, AI availability and unreadable PDFs, and widget refresh while the app is closed.

## Current limits

- The interface is Japanese-only and the campus dataset covers **Higashiyama Campus**.
- A course appears in the timetable only if its TACT site metadata contains a recognizable schedule. The 2026 academic calendar has explicit date handling; other years estimate quarters by month until their calendars are added.
- TACT sessions expire, and university authentication, HTML, or API changes may require app updates. Background refresh and summary processing depend on iOS scheduling.
- AI summaries can omit details, especially when PDFs cannot be read. Confirm submission conditions against TACT's original instructions and attachments.
- GPA/grade-site integration and course reviews are not implemented in this repository.

## References

- [sakai-tasks-mcp](https://github.com/sayt25606-rgb/sakai-tasks-mcp): WebView authentication, Sakai APIs, and session-management reference.
- [tact-extension](https://github.com/matsuokakoki/tact-extension): coursework fetching, submission detection, and caching reference.
- [Signal design kit](SignalKit/README.md): my tact identity, assets, and native design tokens.
