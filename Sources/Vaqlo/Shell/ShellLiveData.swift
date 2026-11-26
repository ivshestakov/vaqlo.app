import AppKit
import Foundation

// Живые данные оболочки: из записей, календаря и очереди моделей. Виды получают
// готовые значения, поэтому те же виды рисуются и на снимках с выдуманными данными.

enum ShellLiveData {
    // MARK: - Боковая панель

    @MainActor
    static func sidebar(store: AppStore) -> SidebarStatus {
        var badges: [ShellSection: Int] = [:]
        let pending = store.library.pending.count
        if pending > 0 { badges[.recordings] = pending }
        return SidebarStatus(
            badges: badges,
            modelLine: modelLine(store: store),
            accountName: NSFullUserName().isEmpty ? NSUserName() : NSFullUserName(),
            accountDetail: nil
        )
    }

    @MainActor
    private static func modelLine(store: AppStore) -> StatusLine {
        if !store.summarizer.workingIDs.isEmpty {
            return StatusLine(tone: .busy, text: L("side.model.summary"), pulse: true)
        }
        if store.transcriber.isWorking {
            return StatusLine(tone: .busy, text: L("side.model.transcribing"), pulse: true)
        }
        return StatusLine(tone: .ok, text: L("side.model.free"))
    }

    // MARK: - Панель инструментов

    static func recordingsSubtitle(total: Int, pending: Int) -> String {
        pending > 0 ? L("tb.recs.pending", total, pending) : L("tb.recs.count", total)
    }

    static func todaySubtitle(_ now: Date) -> String {
        now.formatted(.dateTime.weekday(.wide).day().month(.wide).locale(LocalizationManager.currentLanguage.locale))
    }

    // MARK: - «Сегодня»

    /// Встречи сегодня с участниками. Участников даёт EventKit — поэтому не в каждом `body`,
    /// а по смене календаря и дня.
    @MainActor
    static func todayMeetings(on day: Date) -> [TodayMeeting] {
        CalendarFeed.shared.events(on: day).sorted { $0.start < $1.start }.map { event in
            let people = CalendarService.event(withID: event.id).map { CalendarService.info(for: $0).attendees } ?? []
            return TodayMeeting(id: event.id, title: event.title.isEmpty ? L("today.untitledMeeting") : event.title,
                                start: event.start, end: event.end, people: people)
        }
    }

    /// Записи за вчера и сегодня, новые сверху.
    static func freshRecordings(_ sessions: [Session], now: Date) -> [TodayRecording] {
        let calendar = Calendar.current
        guard let yesterday = calendar.date(byAdding: .day, value: -1, to: calendar.startOfDay(for: now)) else { return [] }
        return sessions.filter { $0.start >= yesterday }.sorted { $0.start > $1.start }.map {
            TodayRecording(id: $0.id, title: recordingTitle($0), start: $0.start, end: $0.end, state: $0.state)
        }
    }

    static func recordingTitle(_ session: Session) -> String {
        session.meetingTitle ?? L("today.untitledRecording", shortTime(session.start))
    }

    static func shortTime(_ date: Date) -> String {
        date.formatted(.dateTime.hour().minute().locale(LocalizationManager.currentLanguage.locale))
    }
}

// MARK: - Дровер

extension DrawerData {
    /// Данные для шага дровера. Файлы записи читаются не на главном потоке.
    @MainActor
    static func load(_ item: DrawerItem, sessions: [Session]) async -> DrawerData {
        switch item {
        case .recording(let id):
            guard let session = sessions.first(where: { $0.id == id }) else { return .missing }
            let title = ShellLiveData.recordingTitle(session)
            let details = await Task.detached(priority: .userInitiated) { RecordingFiles.read(session) }.value
            return .recording(RecordingPeekData(
                id: session.id, title: title, start: session.start, end: session.end, state: session.state,
                people: details.people, eventID: session.meetingEventID, eventTitle: session.meetingTitle,
                summary: details.summary, transcript: details.transcript
            ))
        case .event(let id):
            guard let event = CalendarService.event(withID: id) else { return .missing }
            let info = CalendarService.info(for: event)
            let recordings = sessions
                .filter { $0.meetingEventID == id }
                .sorted { $0.start > $1.start }
                .map { EventPeekData.RecordingLink(id: $0.id, title: ShellLiveData.recordingTitle($0), start: $0.start, end: $0.end) }
            let title = (event.title ?? "").trimmingCharacters(in: .whitespaces)
            return .event(EventPeekData(
                id: id, title: title.isEmpty ? L("today.untitledMeeting") : title,
                start: event.startDate, end: event.endDate,
                location: info.location, conferenceURL: info.conferenceURL.flatMap(URL.init(string:)),
                organizer: info.organizer, people: info.attendees,
                notes: info.notes, recordings: recordings
            ))
        }
    }
}

/// Чтение файлов записи для дровера: участники, начало саммари, первые реплики.
enum RecordingFiles {
    struct Details {
        var people: [String] = []
        var summary: [String] = []
        var transcript: [RecordingPeekData.Line] = []
    }

    static func read(_ session: Session) -> Details {
        var details = Details()
        details.people = session.loadMetadata()?.meeting?.attendees ?? []
        if let text = try? String(contentsOf: Summarizer.summaryURL(for: session), encoding: .utf8) {
            details.summary = SummaryBullets.first(SummarySanitizer.clean(text), limit: 5)
        }
        if let data = try? Data(contentsOf: session.transcriptJSON) {
            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .iso8601
            if let lines = try? decoder.decode([TranscriptLine].self, from: data) {
                details.transcript = lines.prefix(4).map { line in
                    RecordingPeekData.Line(offset: offset(line.time.timeIntervalSince(session.start)),
                                           speaker: TranscriptGrouper.displayLabel(line), text: line.text)
                }
            }
        }
        return details
    }

    private static func offset(_ seconds: TimeInterval) -> String {
        let s = max(0, Int(seconds))
        return s >= 3600 ? String(format: "%d:%02d:%02d", s / 3600, s % 3600 / 60, s % 60)
                         : String(format: "%02d:%02d", s / 60, s % 60)
    }
}

/// Первый маркированный список саммари — то, что дровер показывает пунктами.
enum SummaryBullets {
    static func first(_ markdown: String, limit: Int) -> [String] {
        var bullets: [String] = []
        for raw in markdown.components(separatedBy: .newlines) {
            let line = raw.trimmingCharacters(in: .whitespaces)
            if let marker = ["- ", "* ", "• "].first(where: line.hasPrefix) {
                let text = line.dropFirst(marker.count).replacingOccurrences(of: "**", with: "")
                    .trimmingCharacters(in: .whitespaces)
                if !text.isEmpty { bullets.append(text) }
                if bullets.count == limit { break }
            } else if !bullets.isEmpty, !line.isEmpty {
                break  // список кончился
            }
        }
        return bullets
    }
}
