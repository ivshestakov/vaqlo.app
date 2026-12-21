import AppKit
import Foundation
import Testing
@testable import Vaqlo

private let cal: Calendar = {
    var c = Calendar(identifier: .gregorian)
    c.timeZone = TimeZone(identifier: "Europe/Lisbon")!
    c.firstWeekday = 2
    return c
}()

/// 9 декабря 2026 (среда), hh:mm.
private func t(_ hour: Int, _ minute: Int = 0, day: Int = 9, month: Int = 12) -> Date {
    cal.date(from: DateComponents(year: 2026, month: month, day: day, hour: hour, minute: minute))!
}

private func event(_ id: String, _ start: Date, _ end: Date) -> CalendarEvent {
    CalendarEvent(id: id, title: id, start: start, end: end, color: .systemBlue, attendeeCount: 0)
}

private func rec(_ id: String, _ start: Date, _ end: Date, meeting: String? = nil) -> CalendarRecording {
    CalendarRecording(id: id, start: start, end: end, state: .done, meetingEventID: meeting)
}

@Suite struct DayLayoutTests {
    @Test func recordingStartingBeforeMeetingIsARailAndNarrowsOnlyThatMeeting() {
        // Запись 13:20–13:50, встреча 13:30–14:50; другая встреча 16:00–17:00 без записи.
        let result = DayLayout.place(
            events: [event("call", t(13, 30), t(14, 50)), event("later", t(16), t(17))],
            recordings: [rec("r", t(13, 20), t(13, 50))])
        #expect(result.recordings.map(\.kind) == [.rail])
        #expect(result.recordings[0].recording.start == t(13, 20))  // время записи не подгоняется
        let byID = Dictionary(uniqueKeysWithValues: result.meetings.map { ($0.event.id, $0) })
        #expect(byID["call"]?.leavesRail == true)
        #expect(byID["later"]?.leavesRail == false)
    }

    @Test func recordingOutlivingMeetingKeepsItsRealEnd() {
        // Запись 15:02–16:22, встреча 15:00–16:00.
        let result = DayLayout.place(events: [event("demo", t(15), t(16))],
                                     recordings: [rec("r", t(15, 2), t(16, 22), meeting: "demo")])
        #expect(result.recordings.first?.kind == .rail)
        #expect(result.recordings.first?.recording.end == t(16, 22))
    }

    @Test func recordingWithoutAnyMeetingIsAFullBlock() {
        // Запись 19:00–19:30, встреч в это время нет.
        let result = DayLayout.place(events: [event("demo", t(15), t(16))],
                                     recordings: [rec("slack", t(19), t(19, 30))])
        #expect(result.recordings.first?.kind == .block)
        #expect(result.meetings.first?.leavesRail == false)
    }

    @Test func touchingIntervalsDoNotOverlap() {
        // Встреча кончилась в 14:00, запись началась в 14:00 — это не пересечение.
        let result = DayLayout.place(events: [event("a", t(13), t(14))], recordings: [rec("r", t(14), t(14, 30))])
        #expect(result.recordings.first?.kind == .block)
    }

    @Test func overlappingMeetingsSplitIntoColumns() {
        let result = DayLayout.place(events: [event("a", t(10), t(11)), event("b", t(10, 30), t(11, 30)),
                                              event("c", t(12), t(13))], recordings: [])
        let byID = Dictionary(uniqueKeysWithValues: result.meetings.map { ($0.event.id, $0) })
        #expect(byID["a"]?.columns == 2 && byID["b"]?.columns == 2)
        #expect(byID["a"]?.column != byID["b"]?.column)
        #expect(byID["c"]?.columns == 1)
    }

    @Test func overlappingRailsGetTheirOwnColumns() {
        let result = DayLayout.place(events: [event("a", t(10), t(12))],
                                     recordings: [rec("r1", t(10), t(11)), rec("r2", t(10, 30), t(11, 30))])
        #expect(result.recordings.allSatisfy { $0.kind == .rail && $0.columns == 2 })
    }

    @Test func shortRecordingStillHasAMinute() {
        let r = CalendarRecording(id: "x", start: t(10), end: t(10), state: .done)
        #expect(r.end == t(10, 1))
    }
}

@Suite struct HourSpanTests {
    @Test func workingHoursByDefault() {
        #expect(HourSpan.visibleHours(for: [], calendar: cal) == 8..<20)
    }

    @Test func extendsToEveningRecording() {
        #expect(HourSpan.visibleHours(for: [(t(19), t(21, 30))], calendar: cal) == 8..<22)
    }

    @Test func tooLongSpanFallsBackToWorkingHours() {
        #expect(HourSpan.visibleHours(for: [(t(1), t(2)), (t(22), t(23))], calendar: cal) == 8..<20)
    }

    @Test func hourHeightFitsViewportWithinBounds() {
        #expect(HourSpan.hourHeight(viewport: 600, hours: 12) == 50)
        #expect(HourSpan.hourHeight(viewport: 200, hours: 12) == 40)
        #expect(HourSpan.hourHeight(viewport: 4000, hours: 12) == 140)
    }
}

@Suite struct CalendarNavTests {
    @Test func weekHasSevenDaysStartingMonday() {
        let days = CalendarNav.days(for: t(12), mode: .week, calendar: cal)
        #expect(days.count == 7)
        #expect(cal.component(.weekday, from: days[0]) == 2)
        #expect(days.contains(cal.startOfDay(for: t(12))))
    }

    @Test func monthGridIsWholeWeeks() {
        let grid = CalendarNav.monthGrid(for: t(12), calendar: cal)
        #expect(grid.count % 7 == 0 && (28...42).contains(grid.count))
        #expect(grid.contains(cal.startOfDay(for: t(12, day: 1))))
        #expect(grid.contains(cal.startOfDay(for: t(12, day: 31))))
    }

    @Test func shiftMovesByMode() {
        #expect(cal.component(.month, from: CalendarNav.shift(t(12), mode: .month, by: 1, calendar: cal)) == 1)
        #expect(cal.component(.day, from: CalendarNav.shift(t(12), mode: .week, by: -1, calendar: cal)) == 2)
        #expect(CalendarNav.months(of: t(12), calendar: cal).count == 12)
    }
}

@Suite struct AnchorPolicyTests {
    let now = t(15)

    @Test func reopenedWindowShowsToday() {
        #expect(AnchorPolicy.shouldReturnToToday(navigatedAway: true, wasClosed: true, awaySince: t(14, 50), now: now))
    }

    @Test func shortSwitchKeepsBrowsedDay() {
        #expect(!AnchorPolicy.shouldReturnToToday(navigatedAway: true, wasClosed: false, awaySince: t(13), now: now))
    }

    @Test func longAbsenceShowsToday() {
        #expect(AnchorPolicy.shouldReturnToToday(navigatedAway: true, wasClosed: false, awaySince: t(11, 59), now: now))
    }

    @Test func notBrowsingFollowsToday() {
        #expect(AnchorPolicy.shouldReturnToToday(navigatedAway: false, wasClosed: false, awaySince: t(14, 59), now: now))
    }
}

@Suite struct SourceAppPickerTests {
    @Test func callAppWinsOverMoreFrequentEditor() {
        let samples: [(bundleID: String?, name: String?)] =
            Array(repeating: ("com.microsoft.VSCode", "Code"), count: 5) + [("com.tinyspeck.slackmacgap", "Slack")]
        #expect(SourceAppPicker.pick(samples) == SourceApp(bundleID: "com.tinyspeck.slackmacgap", name: "Slack"))
    }

    @Test func otherwiseMostFrequentAppButNeverSra4() {
        let samples: [(bundleID: String?, name: String?)] =
            [("com.vaqlo.recorder", "sra4"), ("com.vaqlo.recorder", "sra4"), ("com.apple.Safari", "Safari")]
        #expect(SourceAppPicker.pick(samples)?.name == "Safari")
        #expect(SourceAppPicker.pick([]) == nil)
    }
}

@Suite struct InterruptedRecordingTests {
    private func session(end: Date?, state: Session.State, directory: URL = URL(fileURLWithPath: "/nonexistent")) -> Session {
        Session(id: "2026-06-18/110058", directory: directory, start: t(11, day: 18, month: 6), end: end, state: state)
    }

    @Test(arguments: [Session.State.done, .pending, .transcribing])
    func withoutEndStaysOnItsOwnDay(state: Session.State) {
        // Запись 18 июня оборвалась без конца; сегодня 21 декабря.
        let s = session(end: nil, state: state)
        let recording = CalendarRecording(s, now: t(14, 28, day: 21))
        #expect(recording.end == s.start.addingTimeInterval(60))
        #expect(s.duration == 0)  // и не добавляет часов в статистику

        let data = CalendarData(events: { _ in [] }, meetingCounts: { _ in [:] }, recordings: [recording])
        #expect(data.recordings(on: t(12, day: 21), calendar: cal).isEmpty)
        #expect(data.recordings(on: t(12, day: 18, month: 6), calendar: cal).count == 1)
    }

    @Test func liveRecordingGrowsUntilNow() {
        // Конец последнего чанка у идущей записи — ещё не её конец.
        let now = t(11, 40, day: 18, month: 6)
        #expect(CalendarRecording(session(end: nil, state: .recording), now: now).end == now)
        #expect(CalendarRecording(session(end: t(11, 10, day: 18, month: 6), state: .recording), now: now).end == now)
    }

    @Test func finishedRecordingKeepsItsEnd() {
        let end = t(11, 45, day: 18, month: 6)
        #expect(CalendarRecording(session(end: end, state: .done), now: t(14, day: 21)).end == end)
    }

    @Test func endComesFromTheLastTranscriptLine() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        #expect(Session.lastTranscriptTime(in: dir) == nil)

        let lines = [t(11, 20, day: 18, month: 6), t(11, 5, day: 18, month: 6)].map {
            TranscriptLine(time: $0, source: "mic", label: "Я", app: nil, speaker: nil, text: "…")
        }
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        try encoder.encode(lines).write(to: dir.appendingPathComponent("transcript.json"))
        #expect(Session.lastTranscriptTime(in: dir) == t(11, 20, day: 18, month: 6))
    }
}
