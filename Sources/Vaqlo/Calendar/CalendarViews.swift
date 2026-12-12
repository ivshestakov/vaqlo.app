import AppKit
import SwiftUI

// Раздел «Календарь»: встречи — главные блоки, записи стоят в своё настоящее время
// (полоса у правого края рядом со встречей, свой блок, если встречи не было).
// Виды получают данные готовыми (`CalendarData`): живые — из календаря и папки записей,
// для снимков — выдуманные.

/// Что выбрано на сетке: встреча или запись. Справа открывается панель подробностей.
enum CalendarSelection: Hashable {
    case meeting(String)
    case recording(String)
}

/// Данные сетки. Встречи — по дням (кэш `CalendarFeed`), записи — все сразу.
struct CalendarData {
    var events: @MainActor (Date) -> [CalendarEvent]
    /// Сколько встреч в каждом дне отрезка (ключ — начало дня) — для вида «Год».
    var meetingCounts: @MainActor (DateInterval) -> [Date: Int]
    var recordings: [CalendarRecording]

    /// Записи, задевающие день; переходящие через полночь обрезаны по дню.
    func recordings(on day: Date, calendar: Calendar = .current) -> [CalendarRecording] {
        let start = calendar.startOfDay(for: day)
        guard let end = calendar.date(byAdding: .day, value: 1, to: start) else { return [] }
        return recordings.filter { $0.start < end && $0.end > start }.map { rec in
            guard rec.start < start || rec.end > end else { return rec }
            return CalendarRecording(id: rec.id, start: max(rec.start, start), end: min(rec.end, end),
                                     state: rec.state, meetingEventID: rec.meetingEventID,
                                     meetingTitle: rec.meetingTitle, source: rec.source)
        }
    }
}

enum CalendarType {
    static let blockTitle = TypeStyle(family: .sans, size: 12, lineHeight: 15, weight: 600, trackingEm: 0)
    static let blockText = TypeStyle(family: .sans, size: 11, lineHeight: 14, weight: 400, trackingEm: 0)
    static let blockNum = TypeStyle(family: .mono, size: 10.5, lineHeight: 13, weight: 400, trackingEm: 0)
    static let hour = TypeStyle(family: .mono, size: 10.5, lineHeight: 12, weight: 400, trackingEm: 0)
    static let dayName = TypeStyle(family: .sans, size: 11, lineHeight: 14, weight: 600, trackingEm: 0.04)
    static let dayNumber = TypeStyle(family: .sans, size: 18, lineHeight: 22, weight: 500, trackingEm: 0)
    static let title = TypeStyle(family: .sans, size: 20, lineHeight: 26, weight: 600, trackingEm: 0)
}

enum CalendarFormat {
    static var locale: Locale { LocalizationManager.currentLanguage.locale }

    static func time(_ date: Date) -> String {
        date.formatted(.dateTime.hour().minute().locale(locale))
    }

    static func span(_ start: Date, _ end: Date) -> String { "\(time(start))–\(time(end))" }

    /// Подпись часа на шкале: «13:00» или «1 PM» — по 12/24-часовому формату языка.
    static func hourLabel(_ date: Date) -> String {
        let pattern = DateFormatter.dateFormat(fromTemplate: "j", options: 0, locale: locale) ?? ""
        return pattern.contains("a") ? date.formatted(.dateTime.hour().locale(locale)) : time(date)
    }

    static func duration(_ seconds: TimeInterval) -> String {
        let minutes = max(1, Int((seconds / 60).rounded()))
        return minutes < 60 ? L("cal.min", minutes) : L("cal.hmin", minutes / 60, minutes % 60)
    }

    static func capitalized(_ text: String) -> String { text.prefix(1).uppercased() + text.dropFirst() }

    static func title(for date: Date, mode: CalendarMode, short: Bool = false, calendar: Calendar = .current) -> String {
        switch mode {
        case .day where short:
            return capitalized(date.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated).locale(locale)))
        case .day:
            return capitalized(date.formatted(.dateTime.weekday(.wide).day().month(.wide).year().locale(locale)))
        case .week:
            let days = CalendarNav.days(for: date, mode: .week, calendar: calendar)
            guard let first = days.first, let last = days.last else { return "" }
            if calendar.isDate(first, equalTo: last, toGranularity: .month) {
                return capitalized(first.formatted(.dateTime.month(short ? .abbreviated : .wide).year().locale(locale)))
            }
            return "\(first.formatted(.dateTime.day().month(.abbreviated).locale(locale))) – "
                + last.formatted(.dateTime.day().month(.abbreviated).year().locale(locale))
        case .month:
            return capitalized(date.formatted(.dateTime.month(short ? .abbreviated : .wide).year().locale(locale)))
        case .year:
            return date.formatted(.dateTime.year().locale(locale))
        }
    }

    static func stateLabel(_ state: Session.State) -> String {
        switch state {
        case .recording: L("block.recording")
        case .pending: L("block.pending")
        case .transcribing: L("block.transcribing")
        case .done: L("block.done")
        }
    }

    static func stateIcon(_ state: Session.State) -> String {
        switch state {
        case .recording: "record.circle"
        case .pending: "hourglass"
        case .transcribing: "ellipsis"
        case .done: "text.alignleft"
        }
    }
}

// MARK: - Холст раздела

/// Шапка с переключателем режимов и навигацией + сетка текущего режима.
struct CalendarCanvas: View {
    @Binding var mode: CalendarMode
    let anchor: Date
    let data: CalendarData
    let now: Date
    @Binding var selection: CalendarSelection?
    /// Пользователь листает: новая дата, новый режим (или nil — режим прежний).
    let onNavigate: (Date, CalendarMode?) -> Void

    var body: some View {
        VStack(spacing: 0) {
            header
            Palette.line.frame(height: 1)
            switch mode {
            case .day, .week:
                TimeGrid(days: CalendarNav.days(for: anchor, mode: mode), data: data, now: now,
                         selection: $selection,
                         onOpenDay: { onNavigate($0, .day) })
            case .month:
                MonthGrid(anchor: anchor, data: data, now: now, selection: $selection,
                          onOpenDay: { onNavigate($0, .day) })
            case .year:
                YearGrid(anchor: anchor, data: data, now: now,
                         onOpenMonth: { onNavigate($0, .month) },
                         onOpenDay: { onNavigate($0, .day) })
            }
        }
    }

    private func titleText(_ text: String) -> some View {
        Text(text)
            .typeStyle(CalendarType.title)
            .foregroundStyle(Palette.ink)
            .lineLimit(1)
            .fixedSize()
            .accessibilityAddTraits(.isHeader)
    }

    private var header: some View {
        HStack(spacing: Space.s12) {
            // Узко (открыта панель справа) — короткий заголовок вместо обрезанного.
            ViewThatFits(in: .horizontal) {
                titleText(CalendarFormat.title(for: anchor, mode: mode))
                titleText(CalendarFormat.title(for: anchor, mode: mode, short: true))
            }
            .layoutPriority(1)
            Spacer(minLength: Space.s12)
            Segmented(L("cal.mode"), selection: $mode,
                      options: CalendarMode.allCases.map { .init(value: $0, label: $0.title) })
            HStack(spacing: Space.s4) {
                IconButton(L("cal.prev"), systemImage: "chevron.left") {
                    onNavigate(CalendarNav.shift(anchor, mode: mode, by: -1), nil)
                }
                Button(L("today")) { onNavigate(now, nil) }
                    .buttonStyle(LabelButtonStyle(.plain))
                IconButton(L("cal.next"), systemImage: "chevron.right") {
                    onNavigate(CalendarNav.shift(anchor, mode: mode, by: 1), nil)
                }
            }
        }
        .padding(.horizontal, Space.s20)
        .padding(.vertical, Space.s10)
    }
}

// MARK: - День и неделя

/// Шкала часов для одного или семи дней. Час — по высоте окна: рабочий день
/// (расширенный под встречи и записи) помещается без прокрутки, остальное — прокруткой.
struct TimeGrid: View {
    let days: [Date]
    let data: CalendarData
    let now: Date
    @Binding var selection: CalendarSelection?
    let onOpenDay: (Date) -> Void

    @Environment(\.isSnapshot) private var isSnapshot
    @State private var scroll = ScrollPosition()
    private let labelWidth: CGFloat = 52
    private var calendar: Calendar { .current }
    private var isWeek: Bool { days.count > 1 }

    var body: some View {
        let columns = days.map { day in
            DayColumnData(day: day, events: data.events(day), recordings: data.recordings(on: day))
        }
        let intervals = columns.flatMap { column in
            column.events.map { (start: $0.start, end: $0.end) } + column.recordings.map { (start: $0.start, end: $0.end) }
        }
        let hours = HourSpan.visibleHours(for: intervals)
        VStack(spacing: 0) {
            if isWeek { weekHeader }
            GeometryReader { geo in
                let hourHeight = HourSpan.hourHeight(viewport: geo.size.height - Space.s8 - Self.labelRoom,
                                                     hours: hours.count,
                                                     minimum: isWeek ? 34 : 44)
                if isSnapshot {
                    // ImageRenderer не рисует ScrollView: в снимке — видимые часы, обрезанные по окну.
                    Color.clear
                        .overlay(alignment: .top) {
                            grid(columns, hourHeight: hourHeight)
                                .offset(y: -max(hourHeight * CGFloat(hours.lowerBound) - Self.labelRoom, 0))
                        }
                        .clipped()
                } else {
                    let target = max(hourHeight * CGFloat(hours.lowerBound) - Self.labelRoom, 0)
                    ScrollView(.vertical) {
                        grid(columns, hourHeight: hourHeight)
                            .padding(.bottom, Space.s8)
                    }
                    .scrollPosition($scroll)
                    // Новый отрезок или другой размер окна — к первому видимому часу.
                    .onAppear { scroll.scrollTo(y: target) }
                    .onChange(of: days) { scroll.scrollTo(y: target) }
                    .onChange(of: target) { scroll.scrollTo(y: target) }
                }
            }
        }
    }

    /// Сколько места над первой видимой линией часа — под её подпись.
    static let labelRoom: CGFloat = 10

    private func grid(_ columns: [DayColumnData], hourHeight: CGFloat) -> some View {
        ZStack(alignment: .topLeading) {
            hourLines(hourHeight)
            HStack(spacing: 0) {
                Color.clear.frame(width: labelWidth, height: 0)
                ForEach(columns) { column in
                    DayCanvas(column: column, hourHeight: hourHeight, compact: isWeek, selection: $selection)
                        .frame(maxWidth: .infinity)
                        .background(calendar.isDate(column.day, inSameDayAs: now) && isWeek
                                    ? Palette.accSoft.opacity(0.35) : .clear)
                        .overlay(alignment: .leading) { Palette.lineSoft.frame(width: 1) }
                }
            }
            .frame(height: hourHeight * 24)
            nowLine(hourHeight)
        }
        .frame(height: hourHeight * 24)
    }

    private var weekHeader: some View {
        HStack(spacing: 0) {
            Color.clear.frame(width: labelWidth, height: 0)
            ForEach(days, id: \.self) { day in
                let today = calendar.isDate(day, inSameDayAs: now)
                Button { onOpenDay(day) } label: {
                    HStack(spacing: Space.s6) {
                        Text(day.formatted(.dateTime.weekday(.abbreviated).locale(CalendarFormat.locale)))
                            .typeStyle(CalendarType.dayName)
                            .foregroundStyle(today ? Palette.rec : Palette.ink2)
                        Text(day.formatted(.dateTime.day().locale(CalendarFormat.locale)))
                            .typeStyle(CalendarType.dayNumber)
                            .foregroundStyle(today ? Palette.rustInk : Palette.ink)
                            .padding(.horizontal, today ? 6 : 0)
                            .background(today ? Palette.rec : .clear, in: Capsule())
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, Space.s6)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .help(L("cal.openDay"))
            }
        }
        .overlay(alignment: .bottom) { Palette.lineSoft.frame(height: 1) }
    }

    private func hourLines(_ hourHeight: CGFloat) -> some View {
        VStack(spacing: 0) {
            ForEach(0..<24, id: \.self) { hour in
                HStack(alignment: .top, spacing: Space.s6) {
                    Text(hour == 0 ? "" : CalendarFormat.hourLabel(calendar.date(bySettingHour: hour, minute: 0, second: 0, of: now) ?? now))
                        .typeStyle(CalendarType.hour)
                        .foregroundStyle(Palette.ink3)
                        .frame(width: labelWidth - Space.s8, alignment: .trailing)
                        .offset(y: -6)
                    Palette.lineSoft.frame(height: 1)
                }
                .frame(height: hourHeight, alignment: .top)
            }
        }
    }

    @ViewBuilder
    private func nowLine(_ hourHeight: CGFloat) -> some View {
        if let index = days.firstIndex(where: { calendar.isDate($0, inSameDayAs: now) }) {
            GeometryReader { geo in
                let columnWidth = (geo.size.width - labelWidth) / CGFloat(days.count)
                let minutes = CGFloat(calendar.component(.hour, from: now) * 60 + calendar.component(.minute, from: now))
                let y = minutes / 60 * hourHeight
                let x = labelWidth + (isWeek ? columnWidth * CGFloat(index) : 0)
                let width = isWeek ? columnWidth : geo.size.width - labelWidth
                Circle().fill(Palette.rec).frame(width: 8, height: 8).offset(x: x - 4, y: y - 4)
                Palette.rec.frame(width: width, height: 1.5).offset(x: x, y: y - 0.75)
            }
            .allowsHitTesting(false)
        }
    }
}

struct DayColumnData: Identifiable {
    let day: Date
    let events: [CalendarEvent]
    let recordings: [CalendarRecording]
    var id: Date { day }
}

/// Один день на шкале: встречи, полосы записей у правого края, записи без встреч — блоками.
struct DayCanvas: View {
    let column: DayColumnData
    let hourHeight: CGFloat
    let compact: Bool
    @Binding var selection: CalendarSelection?

    private var calendar: Calendar { .current }

    var body: some View {
        let layout = DayLayout.place(events: column.events, recordings: column.recordings)
        let eventsByID = Dictionary(column.events.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        let recordedEvents = Set(column.recordings.compactMap(\.meetingEventID))
        GeometryReader { geo in
            let width = max(geo.size.width - 4, 0)
            let rail = compact ? min(max(width * 0.2, 8), 22) : min(max(width * 0.24, 110), 190)
            ForEach(layout.meetings) { placed in
                let area = width - (placed.leavesRail ? rail + 3 : 0)
                let columnWidth = area / CGFloat(placed.columns)
                Button { selection = .meeting(placed.event.id) } label: {
                    MeetingBlock(event: placed.event, isRecorded: recordedEvents.contains(placed.event.id),
                                 isSelected: isSelected(meeting: placed.event.id), compact: compact,
                                 height: height(placed.event.start, placed.event.end, minimum: 18))
                }
                .buttonStyle(.plain)
                .frame(width: max(columnWidth - 2, 4), height: height(placed.event.start, placed.event.end, minimum: 18))
                .offset(x: 2 + columnWidth * CGFloat(placed.column), y: y(placed.event.start))
            }
            ForEach(layout.recordings) { placed in
                let rec = placed.recording
                let h = height(rec.start, rec.end, minimum: placed.kind == .rail ? 8 : 20)
                switch placed.kind {
                case .rail:
                    let columnWidth = rail / CGFloat(placed.columns)
                    Button { selection = .recording(rec.id) } label: {
                        RecordingRail(recording: rec,
                                      color: rec.meetingEventID.flatMap { eventsByID[$0] }.map { Color(nsColor: $0.color) },
                                      isSelected: isSelected(recording: rec), compact: compact, height: h)
                    }
                    .buttonStyle(.plain)
                    .frame(width: max(columnWidth - 1, 3), height: h)
                    .offset(x: 2 + width - rail + columnWidth * CGFloat(placed.column), y: y(rec.start))
                case .block:
                    let columnWidth = width / CGFloat(placed.columns)
                    Button { selection = .recording(rec.id) } label: {
                        RecordingBlock(recording: rec, isSelected: isSelected(recording: rec), compact: compact, height: h)
                    }
                    .buttonStyle(.plain)
                    .frame(width: max(columnWidth - 2, 4), height: h)
                    .offset(x: 2 + columnWidth * CGFloat(placed.column), y: y(rec.start))
                }
            }
        }
    }

    /// Встреча подсвечена, если выбрана она или её запись.
    private func isSelected(meeting id: String) -> Bool {
        switch selection {
        case .meeting(let selected): selected == id
        case .recording(let recID): column.recordings.first { $0.id == recID }?.meetingEventID == id
        case nil: false
        }
    }

    /// Запись подсвечена, если выбрана она или её встреча.
    private func isSelected(recording rec: CalendarRecording) -> Bool {
        switch selection {
        case .recording(let id): id == rec.id
        case .meeting(let id): rec.meetingEventID == id
        case nil: false
        }
    }

    private func y(_ date: Date) -> CGFloat {
        let start = calendar.startOfDay(for: column.day)
        return CGFloat(date.timeIntervalSince(start)) / 3600 * hourHeight
    }

    private func height(_ start: Date, _ end: Date, minimum: CGFloat) -> CGFloat {
        max(minimum, CGFloat(end.timeIntervalSince(start)) / 3600 * hourHeight - 1)
    }
}

/// Встреча: заливка цветом календаря, полоска слева, название и время.
struct MeetingBlock: View {
    let event: CalendarEvent
    let isRecorded: Bool
    let isSelected: Bool
    let compact: Bool
    let height: CGFloat

    var body: some View {
        let color = Color(nsColor: event.color)
        VStack(alignment: .leading, spacing: 0) {
            Text(event.title.isEmpty ? L("meeting.untitled") : event.title)
                .typeStyle(CalendarType.blockTitle)
                .lineLimit(height > 44 ? 2 : 1)
            if height >= 32 {
                Text(compact ? CalendarFormat.time(event.start) : CalendarFormat.span(event.start, event.end))
                    .typeStyle(CalendarType.blockNum)
                    .foregroundStyle(Palette.ink2)
                    .lineLimit(1)
            }
        }
        .foregroundStyle(Palette.ink)
        .padding(.leading, 7)
        .padding(.trailing, 4)
        .padding(.vertical, 2)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(color.opacity(isSelected ? 0.34 : 0.18))
        .overlay(alignment: .leading) { color.frame(width: 3) }
        .overlay(RoundedRectangle(cornerRadius: 5, style: .continuous)
            .strokeBorder(isSelected ? color : .clear, lineWidth: 1.5))
        .clipShape(RoundedRectangle(cornerRadius: 5, style: .continuous))
        .contentShape(Rectangle())
        .help(help)
        .accessibilityElement(children: .combine)
    }

    private var help: String {
        var parts = [CalendarFormat.span(event.start, event.end), event.title.isEmpty ? L("meeting.untitled") : event.title]
        if event.attendeeCount > 0 { parts.append(L("meeting.peopleCount", event.attendeeCount)) }
        if !isRecorded { parts.append(L("meeting.notRecorded")) }
        return parts.joined(separator: " · ")
    }
}

/// Запись рядом со встречей: полоса у правого края в настоящее время записи.
/// Цвет — встречи, к которой запись привязана; без привязки — акцент приложения.
struct RecordingRail: View {
    let recording: CalendarRecording
    let color: Color?
    let isSelected: Bool
    let compact: Bool
    let height: CGFloat

    var body: some View {
        let fill = recording.state == .recording ? Palette.rec : (color ?? Palette.acc2)
        let opacity: Double = switch recording.state {
        case .recording, .done: 1
        case .transcribing: 0.8
        case .pending: 0.55
        }
        ZStack(alignment: .topLeading) {
            RoundedRectangle(cornerRadius: 4, style: .continuous).fill(fill.opacity(opacity))
            if !compact && height >= 18 {
                VStack(alignment: .leading, spacing: 0) {
                    HStack(spacing: 3) {
                        Image(systemName: CalendarFormat.stateIcon(recording.state)).font(.system(size: 9, weight: .semibold))
                        Text(CalendarFormat.span(recording.start, recording.end)).typeStyle(CalendarType.blockNum)
                    }
                    if height >= 32 {
                        Text(CalendarFormat.stateLabel(recording.state)).typeStyle(CalendarType.blockText).lineLimit(1)
                    }
                }
                .foregroundStyle(.white)
                .padding(.horizontal, 5)
                .padding(.vertical, 2)
            } else if compact && height >= 16 {
                Image(systemName: "mic.fill").font(.system(size: 8, weight: .bold)).foregroundStyle(.white)
                    .frame(maxWidth: .infinity).padding(.top, 3)
            }
        }
        .overlay(RoundedRectangle(cornerRadius: 4, style: .continuous)
            .strokeBorder(isSelected ? Palette.ink : .clear, lineWidth: 1.5))
        .contentShape(Rectangle())
        .help(RecordingHelp.text(recording))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(RecordingHelp.text(recording))
    }
}

/// Запись, рядом с которой встреч не было: свой блок с источником.
struct RecordingBlock: View {
    let recording: CalendarRecording
    let isSelected: Bool
    let compact: Bool
    let height: CGFloat

    var body: some View {
        HStack(alignment: .top, spacing: Space.s4) {
            SourceIcon(source: recording.source, state: recording.state).frame(width: 14, height: 14)
            let name = recording.meetingTitle ?? recording.source?.name ?? L("cal.recording")
            let details = compact ? CalendarFormat.time(recording.start)
                : "\(CalendarFormat.span(recording.start, recording.end)) · \(CalendarFormat.stateLabel(recording.state))"
            if height >= 32 {
                VStack(alignment: .leading, spacing: 0) {
                    Text(name).typeStyle(CalendarType.blockTitle).lineLimit(1)
                    Text(details).typeStyle(CalendarType.blockText).foregroundStyle(Palette.ink2).lineLimit(1)
                }
            } else {
                (Text(name).font(CalendarType.blockTitle.font)
                 + Text("  " + details).font(CalendarType.blockText.font).foregroundColor(Palette.ink2))
                    .lineLimit(1)
            }
        }
        .foregroundStyle(Palette.ink)
        .padding(.horizontal, 5)
        .padding(.vertical, 2)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(recording.state == .recording ? Palette.rec.opacity(0.14) : Palette.soft.opacity(0.85))
        .overlay(RoundedRectangle(cornerRadius: 5, style: .continuous)
            .strokeBorder(isSelected ? Palette.ink : (recording.state == .recording ? Palette.rec : Palette.line),
                          style: StrokeStyle(lineWidth: isSelected ? 1.5 : 1, dash: isSelected ? [] : [4, 3])))
        .clipShape(RoundedRectangle(cornerRadius: 5, style: .continuous))
        .contentShape(Rectangle())
        .help(RecordingHelp.text(recording))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(RecordingHelp.text(recording))
    }
}

enum RecordingHelp {
    static func text(_ rec: CalendarRecording) -> String {
        var parts = [CalendarFormat.span(rec.start, rec.end), CalendarFormat.duration(rec.end.timeIntervalSince(rec.start))]
        if let title = rec.meetingTitle { parts.insert(title, at: 0) } else if let source = rec.source { parts.insert(source.name, at: 0) }
        parts.append(CalendarFormat.stateLabel(rec.state))
        return parts.joined(separator: " · ")
    }
}

/// Значок приложения-источника (Slack, Zoom…) или микрофон, если источника нет.
struct SourceIcon: View {
    let source: SourceApp?
    let state: Session.State

    var body: some View {
        if let icon = SourceIconCache.icon(for: source?.bundleID) {
            Image(nsImage: icon).resizable().interpolation(.high)
        } else {
            Image(systemName: state == .recording ? "record.circle" : "mic")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(state == .recording ? Palette.rec : Palette.ink2)
        }
    }
}

@MainActor
enum SourceIconCache {
    private static var cache: [String: NSImage] = [:]

    static func icon(for bundleID: String?) -> NSImage? {
        guard let bundleID else { return nil }
        if let cached = cache[bundleID] { return cached }
        guard let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleID) else { return nil }
        let icon = NSWorkspace.shared.icon(forFile: url.path)
        cache[bundleID] = icon
        return icon
    }
}

// MARK: - Месяц

struct MonthGrid: View {
    let anchor: Date
    let data: CalendarData
    let now: Date
    @Binding var selection: CalendarSelection?
    let onOpenDay: (Date) -> Void

    private var calendar: Calendar { .current }

    var body: some View {
        let days = CalendarNav.monthGrid(for: anchor)
        let rows = max(days.count / 7, 1)
        VStack(spacing: 0) {
            HStack(spacing: 0) {
                ForEach(days.prefix(7), id: \.self) { day in
                    Text(day.formatted(.dateTime.weekday(.abbreviated).locale(CalendarFormat.locale)))
                        .typeStyle(CalendarType.dayName)
                        .foregroundStyle(Palette.ink2)
                        .frame(maxWidth: .infinity, alignment: .trailing)
                        .padding(.trailing, Space.s8)
                        .padding(.vertical, Space.s4)
                }
            }
            .overlay(alignment: .bottom) { Palette.lineSoft.frame(height: 1) }
            GeometryReader { geo in
                let cellHeight = geo.size.height / CGFloat(rows)
                VStack(spacing: 0) {
                    ForEach(0..<rows, id: \.self) { row in
                        HStack(spacing: 0) {
                            ForEach(days[(row * 7)..<min(row * 7 + 7, days.count)], id: \.self) { day in
                                MonthCell(day: day,
                                          inMonth: calendar.isDate(day, equalTo: anchor, toGranularity: .month),
                                          isToday: calendar.isDate(day, inSameDayAs: now),
                                          events: data.events(day), recordings: data.recordings(on: day),
                                          height: cellHeight, selection: $selection,
                                          onOpenDay: { onOpenDay(day) })
                                    .frame(maxWidth: .infinity)
                                    .frame(height: cellHeight)
                                    .overlay(alignment: .leading) { Palette.lineSoft.frame(width: 1) }
                                    .overlay(alignment: .bottom) { Palette.lineSoft.frame(height: 1) }
                            }
                        }
                    }
                }
            }
        }
    }
}

struct MonthCell: View {
    let day: Date
    let inMonth: Bool
    let isToday: Bool
    let events: [CalendarEvent]
    let recordings: [CalendarRecording]
    let height: CGFloat
    @Binding var selection: CalendarSelection?
    let onOpenDay: () -> Void

    private enum Item: Identifiable {
        case meeting(CalendarEvent, recorded: Bool)
        case recording(CalendarRecording)

        var id: String {
            switch self {
            case .meeting(let e, _): "m:\(e.id)@\(e.start.timeIntervalSince1970)"
            case .recording(let r): "r:\(r.id)"
            }
        }

        var start: Date {
            switch self {
            case .meeting(let e, _): e.start
            case .recording(let r): r.start
            }
        }
    }

    var body: some View {
        let items = self.items
        let capacity = max(Int((height - 28) / 17), 0)
        let shown = items.count > capacity ? max(capacity - 1, 0) : items.count
        VStack(alignment: .leading, spacing: 1) {
            HStack {
                Spacer()
                Button(action: onOpenDay) {
                    Text(day.formatted(.dateTime.day().locale(CalendarFormat.locale)))
                        .typeStyle(CalendarType.blockTitle)
                        .foregroundStyle(isToday ? Palette.rustInk : (inMonth ? Palette.ink : Palette.ink3))
                        .frame(minWidth: 22, minHeight: 22)
                        .background(isToday ? Palette.rec : .clear, in: Circle())
                        .contentShape(Circle())
                }
                .buttonStyle(.plain)
                .help(L("cal.openDay"))
            }
            ForEach(items.prefix(shown)) { item in
                row(item)
            }
            if shown < items.count {
                Text(L("cal.more", items.count - shown))
                    .typeStyle(CalendarType.blockText).foregroundStyle(Palette.ink2)
                    .padding(.leading, Space.s4)
            }
            Spacer(minLength: 0)
        }
        .padding(Space.s4)
        .background(inMonth ? .clear : Palette.soft.opacity(0.35))
        .contentShape(Rectangle())
        .onTapGesture(count: 2, perform: onOpenDay)
    }

    private var items: [Item] {
        let linked = Set(recordings.compactMap(\.meetingEventID))
        let eventIDs = Set(events.map(\.id))
        let meetings = events.map { Item.meeting($0, recorded: linked.contains($0.id)) }
        // Привязанные к встрече этого дня записи видны значком на встрече, остальные — строкой.
        let standalone = recordings.filter { $0.meetingEventID.map { !eventIDs.contains($0) } ?? true }.map(Item.recording)
        return (meetings + standalone).sorted { $0.start < $1.start }
    }

    @ViewBuilder
    private func row(_ item: Item) -> some View {
        switch item {
        case .meeting(let event, let recorded):
            let selected = selection == .meeting(event.id)
            Button { selection = .meeting(event.id) } label: {
            HStack(spacing: Space.s4) {
                Circle().fill(Color(nsColor: event.color)).frame(width: 6, height: 6)
                Text(event.title.isEmpty ? L("meeting.untitled") : event.title)
                    .typeStyle(CalendarType.blockText).lineLimit(1)
                Spacer(minLength: 0)
                if recorded { Image(systemName: "mic.fill").font(.system(size: 8)).foregroundStyle(Palette.acc) }
                Text(CalendarFormat.time(event.start)).typeStyle(CalendarType.blockNum).foregroundStyle(Palette.ink3)
            }
            .padding(.horizontal, Space.s4)
            .frame(height: 16)
            .background(selected ? Color(nsColor: event.color).opacity(0.3) : .clear,
                        in: RoundedRectangle(cornerRadius: 4, style: .continuous))
            .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .help(CalendarFormat.span(event.start, event.end) + " · " + event.title)
        case .recording(let rec):
            let selected = selection == .recording(rec.id)
            Button { selection = .recording(rec.id) } label: {
            HStack(spacing: Space.s4) {
                SourceIcon(source: rec.source, state: rec.state).frame(width: 11, height: 11)
                Text(rec.meetingTitle ?? rec.source?.name ?? L("cal.recording"))
                    .typeStyle(CalendarType.blockText).lineLimit(1)
                Spacer(minLength: 0)
                Text(CalendarFormat.time(rec.start)).typeStyle(CalendarType.blockNum).foregroundStyle(Palette.ink3)
            }
            .padding(.horizontal, Space.s4)
            .frame(height: 16)
            .background(selected ? Palette.accSoft : .clear, in: RoundedRectangle(cornerRadius: 4, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 4, style: .continuous)
                .strokeBorder(Palette.line, style: StrokeStyle(lineWidth: 1, dash: [3, 2])))
            .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .help(RecordingHelp.text(rec))
        }
    }
}

// MARK: - Год

struct YearGrid: View {
    let anchor: Date
    let data: CalendarData
    let now: Date
    let onOpenMonth: (Date) -> Void
    let onOpenDay: (Date) -> Void

    private var calendar: Calendar { .current }

    var body: some View {
        let year = CalendarNav.interval(for: anchor, mode: .year)
        let meetingCounts = data.meetingCounts(year)
        let recordedMinutes = Dictionary(
            data.recordings.filter { year.contains($0.start) }
                .map { (calendar.startOfDay(for: $0.start), $0.end.timeIntervalSince($0.start) / 60) },
            uniquingKeysWith: +)
        GeometryReader { geo in
            let columns = geo.size.width > 1000 ? 4 : 3
            LiveScrollView {
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: Space.s24, alignment: .top), count: columns),
                          spacing: Space.s20) {
                    ForEach(CalendarNav.months(of: anchor), id: \.self) { month in
                        MiniMonth(month: month, now: now, meetingCounts: meetingCounts, recordedMinutes: recordedMinutes,
                                  onOpenMonth: { onOpenMonth(month) }, onOpenDay: onOpenDay)
                    }
                }
                .padding(Space.s20)
            }
        }
    }
}

struct MiniMonth: View {
    let month: Date
    let now: Date
    let meetingCounts: [Date: Int]
    let recordedMinutes: [Date: Double]
    let onOpenMonth: () -> Void
    let onOpenDay: (Date) -> Void

    private var calendar: Calendar { .current }

    var body: some View {
        let days = CalendarNav.monthGrid(for: month)
        VStack(alignment: .leading, spacing: Space.s6) {
            Button(action: onOpenMonth) {
                Text(CalendarFormat.capitalized(month.formatted(.dateTime.month(.wide).locale(CalendarFormat.locale))))
                    .typeStyle(.bodyStrong)
                    .foregroundStyle(calendar.isDate(month, equalTo: now, toGranularity: .month) ? Palette.rec : Palette.ink)
            }
            .buttonStyle(.plain)
            Grid(horizontalSpacing: 2, verticalSpacing: 2) {
                GridRow {
                    ForEach(days.prefix(7), id: \.self) { day in
                        Text(day.formatted(.dateTime.weekday(.narrow).locale(CalendarFormat.locale)))
                            .typeStyle(CalendarType.blockText).foregroundStyle(Palette.ink3)
                            .frame(maxWidth: .infinity)
                    }
                }
                ForEach(0..<(days.count / 7), id: \.self) { row in
                    GridRow {
                        ForEach(days[(row * 7)..<(row * 7 + 7)], id: \.self) { day in
                            dayCell(day)
                        }
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func dayCell(_ day: Date) -> some View {
        if calendar.isDate(day, equalTo: month, toGranularity: .month) {
            let minutes = recordedMinutes[calendar.startOfDay(for: day)] ?? 0
            let meetings = meetingCounts[calendar.startOfDay(for: day)] ?? 0
            let today = calendar.isDate(day, inSameDayAs: now)
            let intensity: Double = minutes == 0 ? 0 : minutes < 30 ? 0.3 : minutes < 120 ? 0.55 : 0.85
            Button { onOpenDay(day) } label: {
                VStack(spacing: 1) {
                    Text(day.formatted(.dateTime.day().locale(CalendarFormat.locale)))
                        .typeStyle(CalendarType.blockNum)
                        .foregroundStyle(today ? Palette.rustInk : (intensity > 0.5 ? Palette.accInk : Palette.ink))
                        .frame(width: 22, height: 22)
                        .background(today ? Palette.rec : Palette.acc.opacity(intensity), in: Circle())
                    Circle().fill(meetings > 0 ? Palette.ink3 : .clear).frame(width: 3, height: 3)
                }
                .frame(maxWidth: .infinity)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .help(dayHelp(day, minutes: minutes, meetings: meetings))
        } else {
            Color.clear.frame(height: 26)
        }
    }

    private func dayHelp(_ day: Date, minutes: Double, meetings: Int) -> String {
        var parts = [day.formatted(.dateTime.day().month(.wide).locale(CalendarFormat.locale))]
        if meetings > 0 { parts.append(L("cal.meetingsCount", meetings)) }
        if minutes > 0 { parts.append(L("cal.recorded", CalendarFormat.duration(minutes * 60))) }
        return parts.joined(separator: " · ")
    }
}
