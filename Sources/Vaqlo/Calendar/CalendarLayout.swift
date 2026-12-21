import Foundation

/// Режим раздела «Календарь», как в Календаре macOS.
enum CalendarMode: String, CaseIterable, Identifiable {
    case day, week, month, year
    var id: String { rawValue }

    var title: String {
        switch self {
        case .day: L("mode.day")
        case .week: L("mode.week")
        case .month: L("mode.month")
        case .year: L("mode.year")
        }
    }
}

/// Откуда запись: приложение, которое было на экране во время записи (Slack, Zoom…).
/// Это контекст, а не источник звука, но для подписи «Slack · 19:00–19:30» его хватает.
struct SourceApp: Hashable {
    let bundleID: String?
    let name: String
}

/// Запись на сетке календаря: только то, что нужно для раскладки и подписи.
struct CalendarRecording: Identifiable, Equatable {
    let id: String
    let start: Date
    let end: Date
    let state: Session.State
    let meetingEventID: String?
    let meetingTitle: String?
    let source: SourceApp?

    init(id: String, start: Date, end: Date, state: Session.State,
         meetingEventID: String? = nil, meetingTitle: String? = nil, source: SourceApp? = nil) {
        self.id = id
        self.start = start
        self.end = max(end, start.addingTimeInterval(60))  // минутная запись всё равно видна
        self.state = state
        self.meetingEventID = meetingEventID
        self.meetingTitle = meetingTitle
        self.source = source
    }

    init(_ session: Session, now: Date = Date()) {
        self.init(id: session.id, start: session.start, end: session.effectiveEnd(now: now), state: session.state,
                  meetingEventID: session.meetingEventID, meetingTitle: session.meetingTitle,
                  source: session.source)
    }
}

/// Раскладка одного дня: встречи — главные блоки, записи стоят в своё настоящее время.
/// Запись, которая пересекается хоть с одной встречей, — полоса у правого края колонки
/// (встреча, с которой она пересекается, сужается на ширину полосы). Запись, рядом с которой
/// встреч нет, — свой блок во всю ширину.
enum DayLayout {
    struct PlacedMeeting: Identifiable, Equatable {
        let event: CalendarEvent
        let column: Int
        let columns: Int
        /// Рядом идёт запись: блок оставляет место под полосу справа.
        let leavesRail: Bool
        var id: String { "\(event.id)@\(event.start.timeIntervalSince1970)" }
    }

    enum RecordingKind: Equatable { case rail, block }

    struct PlacedRecording: Identifiable, Equatable {
        let recording: CalendarRecording
        let kind: RecordingKind
        let column: Int
        let columns: Int
        var id: String { recording.id }
    }

    struct Result: Equatable {
        let meetings: [PlacedMeeting]
        let recordings: [PlacedRecording]
    }

    static func place(events: [CalendarEvent], recordings: [CalendarRecording]) -> Result {
        let railRecordings = recordings.filter { rec in events.contains { overlaps(rec.start, rec.end, $0.start, $0.end) } }
        let railIDs = Set(railRecordings.map(\.id))
        let blockRecordings = recordings.filter { !railIDs.contains($0.id) }

        let meetings = columns(events, start: \.start, end: \.end).map { placed in
            PlacedMeeting(event: placed.item, column: placed.column, columns: placed.columns,
                          leavesRail: railRecordings.contains {
                              overlaps($0.start, $0.end, placed.item.start, placed.item.end)
                          })
        }
        let rails = columns(railRecordings, start: \.start, end: \.end).map {
            PlacedRecording(recording: $0.item, kind: .rail, column: $0.column, columns: $0.columns)
        }
        let blocks = columns(blockRecordings, start: \.start, end: \.end).map {
            PlacedRecording(recording: $0.item, kind: .block, column: $0.column, columns: $0.columns)
        }
        return Result(meetings: meetings, recordings: (rails + blocks).sorted { $0.recording.start < $1.recording.start })
    }

    static func overlaps(_ aStart: Date, _ aEnd: Date, _ bStart: Date, _ bEnd: Date) -> Bool {
        aStart < bEnd && bStart < aEnd
    }

    /// Раскладка пересекающихся интервалов по колонкам (как в Календаре): в группе
    /// пересекающихся каждый получает свою колонку, ширина делится поровну.
    static func columns<T>(_ items: [T], start: KeyPath<T, Date>, end: KeyPath<T, Date>)
        -> [(item: T, column: Int, columns: Int)] {
        var result: [(item: T, column: Int, columns: Int)] = []
        var group: [(item: T, column: Int)] = []
        var columnEnds: [Date] = []
        var groupEnd = Date.distantPast

        func flush() {
            result += group.map { ($0.item, $0.column, max(columnEnds.count, 1)) }
            group = []
            columnEnds = []
        }

        for item in items.sorted(by: { $0[keyPath: start] < $1[keyPath: start] }) {
            if item[keyPath: start] >= groupEnd { flush() }
            let column = columnEnds.firstIndex { $0 <= item[keyPath: start] } ?? columnEnds.count
            if column == columnEnds.count {
                columnEnds.append(item[keyPath: end])
            } else {
                columnEnds[column] = item[keyPath: end]
            }
            group.append((item, column))
            groupEnd = max(groupEnd, item[keyPath: end])
        }
        flush()
        return result
    }
}

/// Какие часы показывать без прокрутки и какой высоты час.
enum HourSpan {
    static let defaultHours = 8..<20

    /// Рабочие часы, расширенные под встречи и записи видимых дней. Если всё вместе
    /// длиннее `maxHours` — показываем рабочие часы, остальное доступно прокруткой.
    static func visibleHours(for intervals: [(start: Date, end: Date)], calendar: Calendar = .current,
                             maxHours: Int = 15) -> Range<Int> {
        var lower = defaultHours.lowerBound
        var upper = defaultHours.upperBound
        for interval in intervals {
            let startHour = calendar.component(.hour, from: interval.start)
            let endComponents = calendar.dateComponents([.hour, .minute], from: interval.end)
            var endHour = (endComponents.hour ?? 0) + ((endComponents.minute ?? 0) > 0 ? 1 : 0)
            if !calendar.isDate(interval.end, inSameDayAs: interval.start) { endHour = 24 }
            lower = min(lower, startHour)
            upper = max(upper, min(endHour, 24))
        }
        return upper - lower <= maxHours ? lower..<upper : defaultHours
    }

    /// Высота часа, чтобы `hours` поместились в `viewport`, в пределах [minimum, maximum].
    static func hourHeight(viewport: CGFloat, hours: Int, minimum: CGFloat = 40, maximum: CGFloat = 140) -> CGFloat {
        guard hours > 0, viewport > 0 else { return minimum }
        return min(max(viewport / CGFloat(hours), minimum), maximum)
    }
}

/// Навигация по датам: какой отрезок показывает режим и куда листать.
enum CalendarNav {
    static func interval(for date: Date, mode: CalendarMode, calendar: Calendar = .current) -> DateInterval {
        let component: Calendar.Component = switch mode {
        case .day: .day
        case .week: .weekOfYear
        case .month: .month
        case .year: .year
        }
        return calendar.dateInterval(of: component, for: date) ?? DateInterval(start: date, duration: 86_400)
    }

    static func shift(_ date: Date, mode: CalendarMode, by step: Int, calendar: Calendar = .current) -> Date {
        let component: Calendar.Component = switch mode {
        case .day: .day
        case .week: .weekOfYear
        case .month: .month
        case .year: .year
        }
        return calendar.date(byAdding: component, value: step, to: date) ?? date
    }

    /// Дни отрезка: 1 для дня, 7 для недели.
    static func days(for date: Date, mode: CalendarMode, calendar: Calendar = .current) -> [Date] {
        let interval = interval(for: date, mode: mode, calendar: calendar)
        var days: [Date] = []
        var day = calendar.startOfDay(for: interval.start)
        while day < interval.end {
            days.append(day)
            guard let next = calendar.date(byAdding: .day, value: 1, to: day) else { break }
            day = next
        }
        return days
    }

    /// Сетка месяца: целые недели от первой недели месяца до последней (4–6 строк по 7 дней).
    static func monthGrid(for date: Date, calendar: Calendar = .current) -> [Date] {
        let month = interval(for: date, mode: .month, calendar: calendar)
        guard let firstWeek = calendar.dateInterval(of: .weekOfYear, for: month.start),
              let lastDay = calendar.date(byAdding: .day, value: -1, to: month.end),
              let lastWeek = calendar.dateInterval(of: .weekOfYear, for: lastDay) else { return [] }
        var days: [Date] = []
        var day = firstWeek.start
        while day < lastWeek.end {
            days.append(day)
            guard let next = calendar.date(byAdding: .day, value: 1, to: day) else { break }
            day = next
        }
        return days
    }

    /// Первые дни 12 месяцев года.
    static func months(of date: Date, calendar: Calendar = .current) -> [Date] {
        let year = interval(for: date, mode: .year, calendar: calendar)
        return (0..<12).compactMap { calendar.date(byAdding: .month, value: $0, to: year.start) }
    }
}

/// Какой день показывать, когда окно снова на экране.
/// Окно открыли заново (закрывали) — сегодня. Окно просто уходило на задний план:
/// если пользователь листал и вернулся в течение `keepFor` — оставляем его день, иначе сегодня.
/// Если не листал (стоял на «сегодня») — всегда сегодня, даже если сутки сменились.
enum AnchorPolicy {
    static let keepFor: TimeInterval = 3 * 3600

    static func shouldReturnToToday(navigatedAway: Bool, wasClosed: Bool, awaySince: Date?, now: Date) -> Bool {
        guard navigatedAway, !wasClosed, let awaySince else { return true }
        return now.timeIntervalSince(awaySince) > keepFor
    }
}

/// Источник записи по таймлайну приложений на экране.
enum SourceAppPicker {
    /// Приложения звонков и мессенджеров: если хоть одно было на экране — источник оно.
    static let callApps: [(keyword: String, name: String)] = [
        ("zoom", "Zoom"), ("teams", "Microsoft Teams"), ("slack", "Slack"), ("telegram", "Telegram"),
        ("whatsapp", "WhatsApp"), ("discord", "Discord"), ("facetime", "FaceTime"), ("skype", "Skype"),
        ("webex", "Webex"), ("signal", "Signal"), ("viber", "Viber"), ("телемост", "Телемост"),
        ("контур.толк", "Контур.Толк"), ("google meet", "Google Meet"),
    ]

    static func pick(_ samples: [(bundleID: String?, name: String?)]) -> SourceApp? {
        var counts: [String: (bundleID: String?, count: Int)] = [:]
        for sample in samples {
            guard let name = sample.name?.trimmingCharacters(in: .whitespaces), !name.isEmpty,
                  !(sample.bundleID ?? "").hasPrefix("com.vaqlo") else { continue }
            counts[name, default: (sample.bundleID, 0)].count += 1
        }
        let ranked = counts.sorted { $0.value.count != $1.value.count ? $0.value.count > $1.value.count : $0.key < $1.key }
        for (name, value) in ranked {
            let lower = name.lowercased()
            if let call = callApps.first(where: { lower.contains($0.keyword) }) {
                return SourceApp(bundleID: value.bundleID, name: call.name)
            }
        }
        return ranked.first.map { SourceApp(bundleID: $0.value.bundleID, name: $0.key) }
    }
}
