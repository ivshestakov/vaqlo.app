import SwiftUI

/// Встреча в блоке «День».
struct TodayMeeting: Identifiable, Equatable {
    let id: String
    let title: String
    let start: Date
    let end: Date
    let people: [String]
}

/// Запись в блоке «Свежие записи».
struct TodayRecording: Identifiable, Equatable {
    let id: String
    let title: String
    let start: Date
    let end: Date?
    let state: Session.State
}

/// «Сегодня» в шаге 3: блоки без почты — «День» и «Свежие записи». Почтовые блоки,
/// «Главное» и «Состояние» — шаг 5 плана M7.
struct TodayView: View {
    let now: Date
    let meetings: [TodayMeeting]
    let recordings: [TodayRecording]
    let pendingCount: Int
    let onPeek: (DrawerItem) -> Void
    let onProcessAll: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: Space.s14) {
            dayPanel.frame(maxWidth: .infinity)
            recordingsPanel.frame(maxWidth: .infinity)
        }
        .frame(maxWidth: 1100, alignment: .top)
        .padding(.horizontal, Space.s20)
        .padding(.top, Space.s4)
        .padding(.bottom, Space.s24)
        .frame(maxWidth: .infinity, alignment: .top)
    }

    /// Ближайшая ещё не начавшаяся встреча — метка «следующая».
    private var nextMeetingID: String? { meetings.first { $0.start > now }?.id }

    private var dayPanel: some View {
        Panel {
            PanelHeader(L("today.day"), systemImage: "calendar", meta: "\(meetings.count)", metaIsNumeric: true)
            if meetings.isEmpty {
                emptyText(L("today.day.empty"))
            } else {
                VStack(spacing: 2) {
                    ForEach(meetings) { meeting in
                        Button { onPeek(.event(meeting.id)) } label: { meetingRow(meeting) }
                            .buttonStyle(RowButtonStyle())
                    }
                }
                .padding(.horizontal, -Space.s8)
            }
        }
    }

    private func meetingRow(_ meeting: TodayMeeting) -> some View {
        let past = meeting.end <= now
        let locale = LocalizationManager.currentLanguage.locale
        return HStack(alignment: .top, spacing: Space.s12) {
            VStack(alignment: .leading, spacing: 0) {
                Text(meeting.start.formatted(.dateTime.hour().minute().locale(locale))).typeStyle(.numStrong)
                Text(meeting.end.formatted(.dateTime.hour().minute().locale(locale)))
                    .typeStyle(.num).foregroundStyle(Palette.ink3)
            }
            .frame(minWidth: 44, alignment: .leading)
            .fixedSize(horizontal: true, vertical: false)  // «9:00 AM» не переносится
            VStack(alignment: .leading, spacing: 2) {
                Text(meeting.title).typeStyle(.bodyStrong).lineLimit(1)
                if !meeting.people.isEmpty {
                    Text(meeting.people.joined(separator: ", "))
                        .typeStyle(.secondary).foregroundStyle(Palette.ink2).lineLimit(1)
                }
                if meeting.id == nextMeetingID {
                    Chip(L("chip.upcoming"), kind: .accent).padding(.top, 2)
                }
            }
            Spacer(minLength: 0)
        }
        .foregroundStyle(past ? Palette.ink2 : Palette.ink)
        .padding(.vertical, 2)
    }

    private var recordingsPanel: some View {
        Panel {
            PanelHeader(L("today.recs"), systemImage: "waveform", meta: "\(recordings.count)", metaIsNumeric: true) {
                if pendingCount > 0 {
                    IconButton(L("top.pending", pendingCount), systemImage: "sparkle", size: .small,
                               badge: pendingCount, action: onProcessAll)
                }
            }
            if recordings.isEmpty {
                emptyText(L("today.recs.empty"))
            } else {
                VStack(spacing: 2) {
                    ForEach(recordings) { recording in
                        Button { onPeek(.recording(recording.id)) } label: { recordingRow(recording) }
                            .buttonStyle(RowButtonStyle())
                    }
                }
                .padding(.horizontal, -Space.s8)
            }
        }
    }

    private func recordingRow(_ recording: TodayRecording) -> some View {
        HStack(spacing: Space.s10) {
            Image(systemName: "waveform").font(.system(size: 14)).foregroundStyle(Palette.acc).frame(width: Metrics.icon)
            VStack(alignment: .leading, spacing: 0) {
                Text(recording.title).typeStyle(.bodyStrong).lineLimit(1)
                Text(DrawerFormat.span(recording.start, recording.end))
                    .typeStyle(.secondary).foregroundStyle(Palette.ink2).lineLimit(1)
            }
            Spacer(minLength: Space.s8)
            RecordingStateChip(state: recording.state)
        }
        .foregroundStyle(Palette.ink)
    }

    private func emptyText(_ text: String) -> some View {
        Text(text).typeStyle(.secondary).foregroundStyle(Palette.ink2).padding(.vertical, Space.s4)
    }
}
