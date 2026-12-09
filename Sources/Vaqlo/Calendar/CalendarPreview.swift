import AppKit
import SwiftUI

/// Снимки раздела «Календарь» на выдуманных данных — только тестовая сборка
/// (`--render-shell` пишет их рядом со снимками «Сегодня»). Неделя 7–13 декабря 2026,
/// «сейчас» — среда 9 декабря, 15:40. В среде — три случая «запись против встречи»:
/// запись раньше встречи, запись дольше встречи, запись без встречи (Slack).
enum CalendarPreview {
    @MainActor static func render(to folder: URL, language: AppLanguage) throws {
        var shots: [(CalendarMode, ColorScheme, String, CalendarSelection?)] = []
        for mode in CalendarMode.allCases {
            shots.append((mode, .light, "light", nil))
            shots.append((mode, .dark, "dark", nil))
        }
        shots.append((.day, .light, "light-selected", .meeting("demo")))
        for (mode, scheme, theme, selection) in shots {
            let renderer = ImageRenderer(content: CalendarPreviewWindow(mode: mode, selection: selection)
                .environment(\.colorScheme, scheme)
                .environment(\.isSnapshot, true)
                .frame(width: 1240, height: 780))
            renderer.scale = 1.5
            let name = "calendar-\(mode.rawValue)-\(theme)"
            guard let image = renderer.cgImage,
                  let png = NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:]) else {
                throw VaqloError("ImageRenderer не нарисовал календарь (\(name))")
            }
            let url = folder.appendingPathComponent("\(name).png")
            try png.write(to: url)
            print(url.path)
        }
    }

    static let now = at(15, 40)

    static func at(_ hour: Int, _ minute: Int = 0, day: Int = 9) -> Date {
        DateComponents(calendar: .current, year: 2026, month: 12, day: day, hour: hour, minute: minute).date ?? Date()
    }

    private static func event(_ id: String, _ title: String, _ start: Date, _ end: Date,
                              _ color: NSColor, people: Int = 0) -> CalendarEvent {
        CalendarEvent(id: id, title: title, start: start, end: end, color: color, attendeeCount: people)
    }

    static let events: [CalendarEvent] = [
        event("standup7", "Daily standup", at(10, 0, day: 7), at(10, 15, day: 7), .systemTeal, people: 6),
        event("plan", "Sprint planning", at(11, 0, day: 7), at(12, 30, day: 7), .systemTeal, people: 8),
        event("lunch", "Lunch with Olga", at(13, 0, day: 8), at(14, 0, day: 8), .systemGray),
        event("standup9", "Daily standup", at(10, 0), at(10, 15), .systemTeal, people: 6),
        event("call", "Client call — Acme", at(13, 30), at(14, 50), .systemPurple, people: 4),
        event("demo", "Product demo", at(15, 0), at(16, 0), .systemTeal, people: 5),
        event("1on1", "1:1 Andrii", at(17, 0), at(17, 30), .systemOrange, people: 2),
        event("review", "Design review", at(11, 0, day: 10), at(12, 0, day: 10), .systemPurple, people: 3),
        event("focus", "Focus time", at(9, 0, day: 11), at(11, 0, day: 11), .systemGray),
        event("retro", "Retro", at(16, 0, day: 11), at(17, 0, day: 11), .systemTeal, people: 7),
        event("board", "Board update", at(10, 0, day: 15), at(11, 0, day: 15), .systemPurple, people: 5),
        event("offsite", "Offsite prep", at(14, 0, day: 18), at(15, 30, day: 18), .systemOrange, people: 4),
    ]

    static let recordings: [CalendarRecording] = [
        CalendarRecording(id: "r-plan", start: at(11, 2, day: 7), end: at(12, 24, day: 7), state: .done,
                          meetingEventID: "plan", meetingTitle: "Sprint planning"),
        CalendarRecording(id: "r-call", start: at(13, 20), end: at(13, 50), state: .done,
                          meetingEventID: "call", meetingTitle: "Client call — Acme"),
        CalendarRecording(id: "r-demo", start: at(15, 2), end: at(16, 22), state: .transcribing,
                          meetingEventID: "demo", meetingTitle: "Product demo"),
        CalendarRecording(id: "r-slack", start: at(19, 0), end: at(19, 30), state: .pending,
                          source: SourceApp(bundleID: "com.tinyspeck.slackmacgap", name: "Slack")),
        CalendarRecording(id: "r-review", start: at(11, 1, day: 10), end: at(11, 58, day: 10), state: .done,
                          meetingEventID: "review", meetingTitle: "Design review"),
        CalendarRecording(id: "r-tg", start: at(18, 10, day: 10), end: at(18, 45, day: 10), state: .done,
                          source: SourceApp(bundleID: "ru.keepcoder.Telegram", name: "Telegram")),
        CalendarRecording(id: "r-nov", start: at(14, 0, day: 20), end: at(15, 10, day: 20), state: .done),
    ]

    static var data: CalendarData {
        CalendarData(
            events: { day in events.filter { Calendar.current.isDate($0.start, inSameDayAs: day) } },
            meetingCounts: { interval in
                Dictionary(events.filter { interval.contains($0.start) }
                    .map { (Calendar.current.startOfDay(for: $0.start), 1) }, uniquingKeysWith: +)
            },
            recordings: recordings)
    }
}

private struct CalendarPreviewWindow: View {
    let mode: CalendarMode
    let selection: CalendarSelection?

    var body: some View {
        ShellLayout(isDrawerOpen: false, onCloseDrawer: {}) {
            Sidebar(status: SidebarStatus(badges: [.calendar: 1],
                                          modelLine: StatusLine(tone: .ok, text: L("side.model.free")),
                                          accountName: "Alex Morgan", accountDetail: nil),
                    selection: .calendar, onSelect: { _ in }, onSettings: {})
        } main: {
            VStack(spacing: 0) {
                ShellToolbar(title: L("nav.calendar"), subtitle: ShellLiveData.recordingsSubtitle(total: 7, pending: 1)) {
                    RecordButton(recordingSince: nil, hotKey: "⌥⌘R") {}
                }
                HStack(spacing: 0) {
                    CalendarCanvas(mode: .constant(mode), anchor: CalendarPreview.now, data: CalendarPreview.data,
                                   now: CalendarPreview.now, selection: .constant(selection), onNavigate: { _, _ in })
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                    if selection != nil {
                        Palette.line.frame(width: 1)
                        LiveScrollView {
                            VStack(alignment: .leading, spacing: Space.s14) {
                                DrawerBody(data: .event(EventPeekData(
                                    id: "demo", title: "Product demo", start: CalendarPreview.at(15), end: CalendarPreview.at(16),
                                    location: nil, conferenceURL: URL(string: "https://meet.google.com/abc-defg-hij"),
                                    organizer: "Julia Hartmann", people: ["Julia Hartmann", "Marc Duval", "Olga Petrenko"],
                                    notes: nil,
                                    recordings: [.init(id: "r-demo", title: "Product demo",
                                                       start: CalendarPreview.at(15, 2), end: CalendarPreview.at(16, 22))])),
                                           onPush: { _ in }, onJoin: { _ in })
                            }
                            .padding(Space.s20)
                        }
                        .frame(width: 440)
                        .background(Palette.panel)
                    }
                }
                .background(Palette.paper)
                .overlay(alignment: .top) { Palette.line.frame(height: 1) }
            }
        } drawer: {
            EmptyView()
        }
    }
}
