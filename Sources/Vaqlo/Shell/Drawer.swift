import SwiftUI

// Дровер: связанное справа поверх окна, 400 pt. Стек до 8 шагов — в `ShellModel`,
// здесь — панель и то, что в ней показываем. Данные приходят готовыми (`DrawerData`):
// живые — из `DrawerData.load`, для снимков — выдуманные.

/// Запись в дровере.
struct RecordingPeekData: Equatable {
    struct Line: Equatable {
        let offset: String
        let speaker: String
        let text: String
    }

    let id: String
    let title: String
    let start: Date
    let end: Date?
    let state: Session.State
    let people: [String]
    let eventID: String?
    let eventTitle: String?
    /// Первые пункты саммари; пусто — саммари нет или в нём нет списка.
    let summary: [String]
    /// Первые реплики транскрипта.
    let transcript: [Line]
}

/// Встреча в дровере.
struct EventPeekData: Equatable {
    struct RecordingLink: Equatable {
        let id: String
        let title: String
        let start: Date
        let end: Date?
    }

    let id: String
    let title: String
    let start: Date
    let end: Date
    let location: String?
    let conferenceURL: URL?
    let organizer: String?
    let people: [String]
    let notes: String?
    let recordings: [RecordingLink]
}

enum DrawerData: Equatable {
    case recording(RecordingPeekData)
    case event(EventPeekData)
    /// Объекта больше нет: запись в корзине, встречу удалили из календаря.
    case missing

    var title: String? {
        switch self {
        case .recording(let r): r.title
        case .event(let e): e.title
        case .missing: nil
        }
    }
}

/// Панель дровера: шапка («Назад», вид объекта, «Открыть …», закрыть) и прокручиваемое содержимое.
struct DrawerPanel<Content: View>: View {
    let kind: String
    /// Заголовок предыдущего шага — для «Назад».
    var backTitle: String?
    var openTitle: String?
    let onBack: () -> Void
    var onOpen: (() -> Void)?
    let onClose: () -> Void
    @ViewBuilder let content: Content

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: Space.s6) {
                if let backTitle {
                    Button(action: onBack) {
                        HStack(spacing: 3) {
                            Image(systemName: "chevron.left").font(.system(size: 11, weight: .semibold))
                            Text(backTitle).typeStyle(drawerBackStyle).lineLimit(1)
                        }
                        .foregroundStyle(Palette.acc)
                        .padding(.leading, 2)
                        .padding(.trailing, Space.s6)
                        .frame(maxWidth: 150, minHeight: Metrics.ctlSm, alignment: .leading)
                        .fixedSize(horizontal: true, vertical: false)
                    }
                    .buttonStyle(.plain)
                    .padding(.leading, -Space.s6)
                    .help(L("drawer.back", backTitle))
                    .accessibilityLabel(L("drawer.back", backTitle))
                    Text("/").typeStyle(.small).foregroundStyle(Palette.ink3).accessibilityHidden(true)
                }
                Text(kind)
                    .textCase(.uppercase)
                    .typeStyle(.label)
                    .foregroundStyle(Palette.ink2)
                    .lineLimit(1)
                    .accessibilityAddTraits(.isHeader)
                Spacer(minLength: Space.s4)
                if let openTitle, let onOpen {
                    IconButton(openTitle, systemImage: "arrow.up.forward.square", size: .small, action: onOpen)
                }
                IconButton(L("drawer.close"), systemImage: "xmark", kind: .ghost, size: .small, action: onClose)
                    .keyboardShortcut(.cancelAction)
            }
            .padding(.leading, 18)
            .padding(.trailing, Space.s12)
            .frame(height: 56)
            .overlay(alignment: .bottom) { Palette.line.frame(height: 1) }

            LiveScrollView {
                VStack(alignment: .leading, spacing: Space.s14) { content }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.top, Space.s16)
                    .padding(.horizontal, 18)
                    .padding(.bottom, 28)
            }
        }
        .foregroundStyle(Palette.ink)
        .background(Palette.paper)
        .background { Rectangle().fill(Palette.paper).shadow(color: Palette.shadow, radius: 20, x: -8, y: 0) }
        .overlay(alignment: .leading) { Palette.line.frame(width: 1) }
        // Под дровером всё скрыто от VoiceOver (`ShellLayout`), он видит только дровер.
        .accessibilityElement(children: .contain)
        .accessibilityAddTraits(.isModal)
        .accessibilityLabel(L("drawer.details", kind))
    }
}

/// «Назад» в шапке дровера: 12 / 500.
private let drawerBackStyle = TypeStyle(family: .sans, size: 12, lineHeight: 18, weight: 500, trackingEm: 0)

/// Содержимое дровера по виду объекта.
struct DrawerBody: View {
    let data: DrawerData?
    let onPush: (DrawerItem) -> Void
    /// Открыть ссылку на созвон.
    let onJoin: (URL) -> Void

    var body: some View {
        switch data {
        case nil:
            ProgressView().controlSize(.small).frame(maxWidth: .infinity)
        case .missing:
            Text(L("drawer.missing")).typeStyle(.body).foregroundStyle(Palette.ink2)
        case .recording(let r):
            RecordingPeek(data: r, onPush: onPush)
        case .event(let e):
            EventPeek(data: e, onPush: onPush, onJoin: onJoin)
        }
    }
}

private struct RecordingPeek: View {
    let data: RecordingPeekData
    let onPush: (DrawerItem) -> Void

    var body: some View {
        Text(data.title).typeStyle(.titleDrawer)
        HStack(spacing: Space.s4) { RecordingStateChip(state: data.state) }
        KeyValueGrid(rows: [
            (L("drawer.when"), DrawerFormat.span(data.start, data.end)),
        ] + (data.people.isEmpty ? [] : [(L("drawer.people"), data.people.joined(separator: ", "))]))

        switch data.state {
        case .done:
            if !data.summary.isEmpty {
                DrawerSection(L("drawer.summary"), systemImage: "sparkle") {
                    VStack(alignment: .leading, spacing: Space.s4) {
                        ForEach(data.summary.indices, id: \.self) { index in
                            HStack(alignment: .firstTextBaseline, spacing: Space.s6) {
                                Text("•").foregroundStyle(Palette.acc)
                                Text(data.summary[index])
                            }
                            .typeStyle(.body)
                        }
                    }
                }
            }
            if !data.transcript.isEmpty {
                DrawerSection(L("drawer.transcript")) {
                    VStack(alignment: .leading, spacing: Space.s8) {
                        ForEach(data.transcript.indices, id: \.self) { index in
                            let line = data.transcript[index]
                            VStack(alignment: .leading, spacing: 2) {
                                HStack(spacing: Space.s8) {
                                    Text(line.offset).typeStyle(.numSmall).foregroundStyle(Palette.ink3)
                                    Text(line.speaker).typeStyle(.bodyStrong).foregroundStyle(Palette.acc)
                                }
                                Text(line.text).typeStyle(.body).lineLimit(4)
                            }
                        }
                        Text(L("drawer.transcriptMore")).typeStyle(.secondary).foregroundStyle(Palette.ink2)
                    }
                }
            }
        case .recording:
            Text(L("drawer.recordingNow")).typeStyle(.body).foregroundStyle(Palette.ink2)
        case .pending, .transcribing:
            Text(L("drawer.notTranscribed")).typeStyle(.body).foregroundStyle(Palette.ink2)
        }

        if let eventID = data.eventID {
            DrawerSection(L("drawer.event")) {
                DrawerLink(systemImage: "calendar", title: data.eventTitle ?? data.title,
                           subtitle: DrawerFormat.span(data.start, data.end)) { onPush(.event(eventID)) }
            }
        }
    }
}

private struct EventPeek: View {
    let data: EventPeekData
    let onPush: (DrawerItem) -> Void
    let onJoin: (URL) -> Void

    var body: some View {
        Text(data.title).typeStyle(.titleDrawer)
        KeyValueGrid(rows: [(L("drawer.when"), DrawerFormat.span(data.start, data.end))]
            + (data.location.map { [(L("drawer.where"), $0)] } ?? [])
            + (data.organizer.map { [(L("drawer.organizer"), $0)] } ?? [])
            + (data.people.isEmpty ? [] : [(L("drawer.people"), data.people.joined(separator: ", "))]))

        if let url = data.conferenceURL {
            Button { onJoin(url) } label: {
                Label(L("drawer.join", DrawerFormat.conferenceName(url)), systemImage: "video")
            }
            .buttonStyle(LabelButtonStyle(.primary))
        }

        if let notes = data.notes, !notes.isEmpty {
            DrawerSection(L("drawer.notes")) {
                Text(notes).typeStyle(.secondary).foregroundStyle(Palette.ink2).lineLimit(8).textSelection(.enabled)
            }
        }

        if !data.recordings.isEmpty {
            DrawerSection(L("drawer.eventRecordings")) {
                VStack(spacing: 2) {
                    ForEach(data.recordings, id: \.id) { rec in
                        DrawerLink(systemImage: "waveform", title: rec.title,
                                   subtitle: DrawerFormat.span(rec.start, rec.end)) { onPush(.recording(rec.id)) }
                    }
                }
            }
        }
    }
}

/// Раздел дровера: заголовок группы и содержимое.
private struct DrawerSection<Content: View>: View {
    let title: String
    var systemImage: String?
    @ViewBuilder let content: Content

    init(_ title: String, systemImage: String? = nil, @ViewBuilder content: () -> Content) {
        self.title = title
        self.systemImage = systemImage
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s8) {
            LabelText(title, systemImage: systemImage)
            content
        }
    }
}

/// «Когда / Где / Участники»: подписи слева, значения справа.
private struct KeyValueGrid: View {
    let rows: [(String, String)]

    var body: some View {
        Grid(alignment: .leadingFirstTextBaseline, horizontalSpacing: Space.s12, verticalSpacing: Space.s4) {
            ForEach(rows.indices, id: \.self) { index in
                GridRow {
                    Text(rows[index].0).typeStyle(.secondary).foregroundStyle(Palette.ink2)
                    Text(rows[index].1).typeStyle(.secondary).foregroundStyle(Palette.ink)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        }
    }
}

/// Ссылка на связанный объект: шаг вглубь дровера.
struct DrawerLink: View {
    let systemImage: String
    let title: String
    let subtitle: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: Space.s8) {
                Image(systemName: systemImage).font(.system(size: 13)).foregroundStyle(Palette.acc).frame(width: Metrics.icon)
                Text(title).typeStyle(.bodyStrong).lineLimit(1)
                Text(subtitle).typeStyle(.secondary).foregroundStyle(Palette.ink2).lineLimit(1)
                Spacer(minLength: 0)
            }
            .foregroundStyle(Palette.ink)
        }
        .buttonStyle(RowButtonStyle(minHeight: Metrics.ctl))
    }
}

/// Строка-кнопка: под курсором `hover`. Строки «Сегодня», ссылки дровера.
struct RowButtonStyle: ButtonStyle {
    var minHeight: CGFloat = Metrics.row

    func makeBody(configuration: Configuration) -> some View {
        RowButtonBody(configuration: configuration, minHeight: minHeight)
    }
}

private struct RowButtonBody: View {
    let configuration: ButtonStyleConfiguration
    let minHeight: CGFloat
    @Environment(\.isEnabled) private var isEnabled
    @State private var hovering = false

    var body: some View {
        configuration.label
            .padding(.horizontal, Space.s8)
            .padding(.vertical, Space.s4)
            .frame(maxWidth: .infinity, minHeight: minHeight, alignment: .leading)
            .background((hovering && isEnabled) || configuration.isPressed ? Palette.hover : .clear,
                        in: RoundedRectangle(cornerRadius: Radius.ctl, style: .continuous))
            .contentShape(Rectangle())
            .onHover { hovering = $0 }
    }
}

/// Метка состояния записи.
struct RecordingStateChip: View {
    let state: Session.State

    var body: some View {
        switch state {
        case .done: Chip(L("chip.rec.done"), kind: .done)
        case .transcribing: Chip(L("chip.rec.transcribing"), kind: .accent)
        case .recording: Chip(L("chip.rec.recording"), kind: .due)
        case .pending: Chip(L("chip.rec.pending"))
        }
    }
}

enum DrawerFormat {
    /// «6 нояб., 10:00–10:45» — день и время на языке интерфейса.
    static func span(_ start: Date, _ end: Date?) -> String {
        let locale = LocalizationManager.currentLanguage.locale
        let day = start.formatted(.dateTime.day().month(.abbreviated).locale(locale))
        let from = start.formatted(.dateTime.hour().minute().locale(locale))
        guard let end else { return "\(day), \(from)" }
        return "\(day), \(from)–\(end.formatted(.dateTime.hour().minute().locale(locale)))"
    }

    /// Название сервиса созвона по адресу ссылки.
    static func conferenceName(_ url: URL) -> String {
        let host = url.host()?.lowercased() ?? ""
        if host.hasSuffix("meet.google.com") { return "Google Meet" }
        if host.hasSuffix("zoom.us") { return "Zoom" }
        if host.hasSuffix("teams.microsoft.com") || host.hasSuffix("teams.live.com") { return "Microsoft Teams" }
        if host.hasSuffix("slack.com") { return "Slack" }
        return host.isEmpty ? url.absoluteString : host
    }
}
