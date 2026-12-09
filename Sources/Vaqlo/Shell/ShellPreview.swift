import AppKit
import SwiftUI

/// Снимки оболочки для проверки — только тестовая сборка. Данные выдуманные, как в прототипе:
/// живое окно показывает настоящие встречи и записи, их снимать нельзя.
/// `sra4 Dev --render-shell <папка>` пишет «Сегодня» без дровера и с дровером, в обеих темах.
enum ShellPreview {
    @MainActor static func render(to folder: URL) throws {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let language = LocalizationManager.shared.language  // язык интерфейса из настроек
        var shots: [(ColorScheme, String, Bool, AppLanguage)] = []
        for (scheme, theme) in [(ColorScheme.light, "light"), (.dark, "dark")] {
            for drawer in [false, true] { shots.append((scheme, theme, drawer, language)) }
        }
        // Английский — для проверки длины строк (долг круга 1).
        if language != .en { shots.append((.light, "light", false, .en)); shots.append((.light, "light", true, .en)) }
        for (scheme, theme, drawer, lang) in shots {
            LocalizationManager.currentLanguage = lang
            defer { LocalizationManager.currentLanguage = language }
            let renderer = ImageRenderer(content: ShellPreviewWindow(drawerOpen: drawer)
                .environment(\.colorScheme, scheme)
                .environment(\.isSnapshot, true)
                .frame(width: 1240, height: 780))
            renderer.scale = 1.5
            let name = "shell-\(drawer ? "drawer" : "today")-\(theme)\(lang == language ? "" : "-\(lang.rawValue)")"
            guard let image = renderer.cgImage,
                  let png = NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:]) else {
                throw VaqloError("ImageRenderer не нарисовал оболочку (\(name))")
            }
            let url = folder.appendingPathComponent("\(name).png")
            try png.write(to: url)
            print(url.path)
        }
        try CalendarPreview.render(to: folder, language: language)
    }
}

private struct ShellPreviewWindow: View {
    let drawerOpen: Bool

    var body: some View {
        ShellLayout(isDrawerOpen: drawerOpen, onCloseDrawer: {}) {
            Sidebar(status: SidebarStatus(
                        badges: [.calendar: 1],
                        modelLine: drawerOpen ? StatusLine(tone: .busy, text: L("side.model.summary"), pulse: true)
                                              : StatusLine(tone: .ok, text: L("side.model.free")),
                        accountName: "Alex Morgan",
                        accountDetail: nil),
                    selection: .today, onSelect: { _ in }, onSettings: {})
        } main: {
            VStack(spacing: 0) {
                ShellToolbar(title: L("side.today"), subtitle: ShellLiveData.todaySubtitle(Self.now)) {
                    RecordButton(recordingSince: drawerOpen ? Date().addingTimeInterval(-462) : nil,
                                 hotKey: "⌥⌘R") {}
                }
                TodayView(now: Self.now, meetings: Self.meetings, recordings: Self.recordings,
                          pendingCount: 1, onPeek: { _ in }, onProcessAll: {})
                Spacer(minLength: 0)
            }
        } drawer: {
            DrawerPanel(kind: L("drawer.event"), backTitle: "Q1 budget review", onBack: {}, onClose: {}) {
                DrawerBody(data: .event(Self.event), onPush: { _ in }, onJoin: { _ in })
            }
        }
    }

    // Пятница, 6 ноября 2026, 10:20.
    static let now = time(10, 20)

    static func time(_ hour: Int, _ minute: Int, dayOffset: Int = 0) -> Date {
        let day = DateComponents(calendar: .current, year: 2026, month: 11, day: 6 + dayOffset, hour: hour, minute: minute)
        return day.date ?? Date()
    }

    static let meetings = [
        TodayMeeting(id: "m1", title: "Q1 budget review", start: time(9, 0), end: time(9, 45),
                     people: ["Julia Hartmann", "Marc Duval"]),
        TodayMeeting(id: "m2", title: "Weekly design sync", start: time(11, 0), end: time(11, 30),
                     people: ["Olga Petrenko"]),
        TodayMeeting(id: "m3", title: "Vendor call", start: time(14, 0), end: time(15, 0),
                     people: ["Marc Duval", "Tom Becker", "Lena Vogt"]),
    ]

    static let recordings = [
        TodayRecording(id: "r1", title: "Q1 budget review", start: time(9, 1), end: time(9, 44), state: .done),
        TodayRecording(id: "r2", title: L("today.untitledRecording", ShellLiveData.shortTime(time(8, 30))),
                       start: time(8, 30), end: time(8, 41), state: .pending),
        TodayRecording(id: "r3", title: "Retro", start: time(16, 0, dayOffset: -1), end: time(16, 50, dayOffset: -1),
                       state: .done),
    ]

    static let event = EventPeekData(
        id: "m1", title: "Q1 budget review", start: time(9, 0), end: time(9, 45),
        location: "Room 4.12", conferenceURL: URL(string: "https://meet.google.com/abc-defg-hij"),
        organizer: "Julia Hartmann", people: ["Julia Hartmann", "Marc Duval", "Olga Petrenko"],
        notes: "Agenda: vendor budget for Q1, the travel freeze, next steps.",
        recordings: [.init(id: "r1", title: "Q1 budget review", start: time(9, 1), end: time(9, 44))]
    )
}
