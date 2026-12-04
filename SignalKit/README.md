# my tact · Signal kit

**Selected direction F.** Electric blue, geometric typography, the `t:` signature, and compact information layouts.

[Open the editable Figma kit](https://www.figma.com/design/ISASiobenGN9lP7OdB6dzw?node-id=7-243)

Open `index.html` or `preview.png` for the overview. The original six explorations remain on their own Figma page. The selected direction is on **02 · Signal kit**.

## Included

| Item | Location |
| --- | --- |
| Assignment, timetable, settings, and dark assignment designs | Figma / `preview.png` |
| Small, medium, and large widget layouts | Figma / `preview.png` |
| Connect, cached, reconnect, and empty-state references | Figma / `preview.png` |
| Editable task rows, button states, tab selections, timetable cells, sync messages | Figma component area |
| Primary, blue, and reversed wordmark | `assets/wordmark-*.svg` |
| Standalone signature | `assets/mark-blue.svg`, `mark-white.svg` |
| Opaque square 1024 px app icons | `assets/app-icon-1024.png`, `app-icon-dark-1024.png` |
| Editable icon masters | `assets/app-icon.svg`, `app-icon-dark.svg` |
| Light/dark semantic colors, spacing, radii, typography | `tokens/design-tokens.json`, `tokens/tokens.css` |
| Adaptive vector wordmark and mark image sets | `SignalAssets.xcassets` |
| Native theme, exact signature shape, task row, primary button, sync status | `swiftui/MyTactDesign.swift` |
| Large count, next-class card, wordmark view | `swiftui/MyTactCompactViews.swift` |

## Identity

The name is **my tact**. The colon belongs to the visual signature; it does not need to be appended in plain text, app metadata, or accessibility labels. Use **TACT** for the university service.

The core color is `#254DE4`. Ink is `#18254B`; the light canvas is `#F5F6FA`. Avoid gradients, shiny effects, pseudo-3D phone mockups, and decorative task illustrations. Let typography and information hierarchy carry the design.

## Typography

The logo uses **Space Grotesk Bold**, exported as outlines. No font installation is needed for supplied SVGs or the adaptive image assets. The Figma display count also uses Space Grotesk Bold. Content uses native iOS text styles; Figma uses Noto Sans JP for Japanese specimen text and SF Pro for times.

No font software is bundled. `MyTactPendingCount` uses Space Grotesk Bold if the app registers that font; otherwise it uses a native rounded bold fallback. That fallback is intentionally documented and will differ slightly from the Figma count. The exact logo always comes from the vector assets.

## Native adoption

1. Add both files in `swiftui/` and `SignalAssets.xcassets` to the app target. Add shared reference views to the widget target only where needed.
2. Set the root tint to `MyTactTheme.ColorToken.action` and the page background to `.canvas`.
3. Keep the current **課題 / 時間割 / 設定** navigation. Bind the supplied views to the existing app models and actions.
4. Populate assignment titles, types, absolute deadlines, urgency, next-class details, and the last successful sync from real app state. Reference data is sample data.
5. Use the square PNG to replace the existing icon image when adopting the identity. Do not apply a corner mask to the source; the operating system supplies it. The dark PNG is an optional artwork variant, not an already-configured appearance in the existing app.
6. Use the Figma widget compositions as layout references. Validate actual family dimensions, accessibility, accented appearance, and refresh states with WidgetKit on supported devices.

The Swift files are design reference components. They are not currently part of either app target. Source, project settings, authentication, and sync logic are unchanged.

## Figma organization

The kit uses primitive colors and aliased semantic colors, with explicit scopes and code syntax. The current plan allows one mode per collection, so **Signal / Light** and **Signal / Dark** are separate collections. The portable JSON and native Swift theme expose the same two themes. Main components are outside the review board; visible repeated rows and timetable cells are instances.

## Review status

The Figma board was visually reviewed, including a targeted dark-mode refinement. SVGs and JSON were validated; the native reference passes Swift 5 / iOS 17 simulator type-checking. Token-level text contrast and icon opacity checks are recorded in `VALIDATION.md`. Native runtime and on-device widget verification remain part of adoption.
