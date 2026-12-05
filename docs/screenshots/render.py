#!/usr/bin/env python3
"""Render documentation previews from native components; never read account data.

Requires macOS 15+ and an Xcode toolchain. Run from any directory:
    python3 docs/screenshots/render.py
These are component previews, not iOS Simulator screenshots.
"""
from pathlib import Path
import subprocess
import struct
import tempfile

ROOT = Path(__file__).resolve().parents[2]
with tempfile.TemporaryDirectory(prefix="my-tact-docs-") as temporary:
    work = Path(temporary)
    theme = (ROOT / "Shared/MyTactDesign.swift").read_text()
    theme = theme.replace("import UIKit", "import AppKit")
    start = theme.index("        fileprivate static func adaptive")
    end = theme.index("\n    enum Space", start)
    theme = theme[:start] + '''        fileprivate static func adaptive(_ light: UInt32, _ dark: UInt32) -> Color {
            Color(nsColor: NSColor(name: nil) { appearance in
                let hex = appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua ? dark : light
                return NSColor(srgbRed: CGFloat((hex >> 16) & 255) / 255,
                               green: CGFloat((hex >> 8) & 255) / 255,
                               blue: CGFloat(hex & 255) / 255, alpha: 1)
            })
        }
    }
''' + theme[end:]
    theme = theme.replace('Image("BrandWordmark")', 'Image(nsImage: NSImage(contentsOfFile: CommandLine.arguments[2])!)')
    theme = theme.replace("UIFont(name:", "NSFont(name:")
    (work / "Theme.swift").write_text(theme)

    # Reuse the app's grid and cells. Omit the iOS-only navigation/sheet wrapper.
    weekly = (ROOT / "App/WeeklyTimetableView.swift").read_text()
    grid = weekly[weekly.index("    private func grid("):]
    grid = grid.replace(".current()", ".current(at: previewDate)").replace(".now", "previewDate")
    (work / "Grid.swift").write_text('''import SwiftUI
struct DocumentationTimetable: View {
    let classes: [TimetableClass]?
    let rooms: [String: String]
    let accents: [String: String]
    let term = TimetableTerm.current(at: previewDate)
    let weekdays = Array(2...6)
    @ScaledMetric(relativeTo: .subheadline) private var rowHeight: CGFloat = 94
    func edit(_ term: TimetableTerm, _ slot: TimetableSlot?) {}
    var body: some View {
        let lessons = (classes ?? []).filter(term.includes)
        let pairs = lessons.flatMap { lesson in lesson.slots.map { ($0, lesson) } }
        let slots = Dictionary(grouping: pairs, by: { $0.0 }).mapValues { $0.map { $0.1 } }
        grid(periods: Array(1...5), bySlot: slots)
    }
''' + grid)
    widget = (ROOT / "Shared/WidgetCard.swift").read_text()
    # Explicit equivalent of @Entry so preview builds need no macro subprocess.
    widget = widget.replace("    @Entry var widgetTextScale: CGFloat = 1", """    var widgetTextScale: CGFloat {
        get { self[DocumentationTextScale.self] }
        set { self[DocumentationTextScale.self] = newValue }
    }""")
    widget += "\nprivate struct DocumentationTextScale: EnvironmentKey { static let defaultValue: CGFloat = 1 }\n"
    (work / "WidgetCard.swift").write_text(widget)
    # Models and views are copied only into temporary build files. Persistence
    # APIs remain unused; explicit fictional rooms/accents are supplied below.
    sources = ["Shared/Assignments.swift", "Shared/Timetable.swift", "Shared/TACTClient.swift",
               "Shared/AssignmentSummaries.swift", "Shared/TimetableWidget.swift"]
    command = ["swiftc", "-parse-as-library", "-module-cache-path", str(work / "module-cache")]
    command += [str(ROOT / source) for source in sources]
    command += [str(work / "Theme.swift"), str(work / "Grid.swift"), str(work / "WidgetCard.swift"),
                str(Path(__file__).with_name("PreviewContent.swift")), "-o", str(work / "render")]
    subprocess.run(command, check=True)
    subprocess.run([str(work / "render"), str(Path(__file__).parent),
                    str(ROOT / "SignalKit/assets/wordmark-ink.png")], check=True)
    # Drop optional metadata without decoding or changing image pixels.
    for name in ("assignments.png", "timetable.png", "widget.png"):
        path = Path(__file__).with_name(name)
        data = path.read_bytes()
        clean = bytearray(data[:8])
        offset = 8
        while offset < len(data):
            length = struct.unpack(">I", data[offset:offset + 4])[0]
            end = offset + length + 12
            if data[offset + 4:offset + 8] not in (b"tEXt", b"zTXt", b"iTXt", b"eXIf"):
                clean.extend(data[offset:end])
            offset = end
        path.write_bytes(clean)
