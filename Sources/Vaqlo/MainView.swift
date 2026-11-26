import SwiftUI

/// Главное окно sra4: оболочка из M6 — боковая панель, панель инструментов раздела,
/// дровер. Виды оболочки получают готовые значения; здесь они собираются из сервисов.
struct MainView: View {
    @EnvironmentObject var store: AppStore
    @StateObject private var model = ShellModel()
    @ObservedObject private var library = AppStore.shared.library
    @ObservedObject private var transcriber = AppStore.shared.transcriber
    @ObservedObject private var summarizer = AppStore.shared.summarizer
    @ObservedObject private var calendarFeed = CalendarFeed.shared
    @State private var showTrash = false
    @State private var todayMeetings: [TodayMeeting] = []
    @State private var drawerCache: [DrawerItem: DrawerData] = [:]

    enum TimelineMode: String, CaseIterable {
        case day = "День"
        case week = "Неделя"

        var title: String {
            switch self {
            case .day: L("mode.day")
            case .week: L("mode.week")
            }
        }
    }

    var body: some View {
        ShellLayout(isDrawerOpen: model.drawerTop != nil, isSheetOpen: showTrash, onCloseDrawer: model.closeDrawer) {
            Sidebar(status: ShellLiveData.sidebar(store: store),
                    selection: model.section,
                    onSelect: model.go,
                    onSettings: openSettings)
        } main: {
            VStack(spacing: 0) {
                toolbar
                content
            }
        } drawer: {
            drawer
        }
        .frame(minWidth: 980, minHeight: 600)
        .sheet(isPresented: $showTrash) {
            TrashView()
                .environmentObject(store)
                .frame(width: 640, height: 460)
        }
        .alert(L("err.title"), isPresented: Binding(
            get: { store.recordingError != nil },
            set: { if !$0 { store.recordingError = nil } }
        )) {
            Button(L("common.ok"), role: .cancel) {}
        } message: {
            Text(store.recordingError ?? "")
        }
        .onAppear { store.library.rescan() }
        .task(id: calendarFeed.revision) { refreshMeetings() }
        .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged)) { _ in refreshMeetings() }
        .onChange(of: model.drawer.isEmpty) {
            if model.drawer.isEmpty { drawerCache = [:] }  // закрыли — в следующий раз читаем заново
        }
        .task(id: drawerReloadKey) { await loadDrawerTop() }
    }

    // MARK: - Панель инструментов

    @ViewBuilder
    private var toolbar: some View {
        switch model.section {
        case .today:
            ShellToolbar(title: L("side.today"), subtitle: ShellLiveData.todaySubtitle(Date())) {
                recordButton
            }
        case .recordings:
            ShellToolbar(title: L("nav.recordings"),
                         subtitle: ShellLiveData.recordingsSubtitle(total: library.sessions.count,
                                                                    pending: library.pending.count)) {
                if transcriber.isWorking {
                    ProgressView().controlSize(.small).help(L("top.transcribing"))
                        .frame(width: Metrics.ctl, height: Metrics.ctl)
                } else {
                    IconButton(library.pending.isEmpty ? L("top.noPending") : L("top.pending", library.pending.count),
                               systemImage: "sparkle", badge: library.pending.isEmpty ? nil : library.pending.count) {
                        transcriber.transcribeAllPending()
                    }
                    .disabled(library.pending.isEmpty)
                }
                IconButton(L("top.trash"), systemImage: "trash") { showTrash = true }
                ToolbarGap()
                ToolbarSearch(placeholder: L("search.placeholder"), text: $model.recordingsQuery, isOpen: $model.searchOpen)
                recordButton
            }
        }
    }

    private var recordButton: some View {
        RecordButton(recordingSince: store.isRecording ? (store.recorder.sessionStart ?? Date()) : nil,
                     hotKey: store.hotKeyDescription) { store.toggleRecording() }
    }

    // MARK: - Разделы

    @ViewBuilder
    private var content: some View {
        switch model.section {
        case .today:
            ScrollView {
                TimelineView(.everyMinute) { context in
                    TodayView(now: context.date,
                              meetings: todayMeetings,
                              recordings: ShellLiveData.freshRecordings(library.sessions, now: context.date),
                              pendingCount: library.pending.count,
                              onPeek: model.show,
                              onProcessAll: { transcriber.transcribeAllPending() })
                }
            }
        case .recordings:
            RecordingsSection(model: model)
        }
    }

    // MARK: - Дровер

    @ViewBuilder
    private var drawer: some View {
        if let item = model.drawerTop {
            let data = drawerCache[item]
            DrawerPanel(kind: Self.kind(of: item),
                        backTitle: model.drawerPrevious.map { drawerCache[$0]?.title ?? Self.kind(of: $0) },
                        openTitle: openTitle(item, data),
                        onBack: model.back,
                        onOpen: { open(data) },
                        onClose: model.closeDrawer) {
                DrawerBody(data: data, onPush: model.push, onJoin: { NSWorkspace.shared.open($0) })
            }
            .id(item)  // новый шаг — новая прокрутка и фокус VoiceOver на заголовке
        }
    }

    private static func kind(of item: DrawerItem) -> String {
        switch item {
        case .recording: L("drawer.recording")
        case .event: L("drawer.event")
        }
    }

    /// «Открыть …» есть у записи; у встречи появится с разделом «Календарь» (M9).
    private func openTitle(_ item: DrawerItem, _ data: DrawerData?) -> String? {
        if case .recording = item, case .recording = data { return L("drawer.openRecording") }
        return nil
    }

    private func open(_ data: DrawerData?) {
        if case .recording(let recording) = data { model.openRecording(id: recording.id, start: recording.start) }
    }

    /// Ключ перечитывания: другой шаг дровера или поменялось состояние записи в нём.
    private var drawerReloadKey: String {
        guard let item = model.drawerTop else { return "" }
        switch item {
        case .recording(let id):
            let state = library.sessions.first { $0.id == id }.map { "\($0.state)" } ?? "gone"
            return "rec:\(id):\(state)"
        case .event(let id):
            return "event:\(id):\(calendarFeed.revision)"
        }
    }

    private func loadDrawerTop() async {
        guard let item = model.drawerTop else { return }
        let data = await DrawerData.load(item, sessions: library.sessions)
        guard !Task.isCancelled else { return }
        drawerCache[item] = data
    }

    private func refreshMeetings() {
        todayMeetings = ShellLiveData.todayMeetings(on: Date())
    }

    private func openSettings() {
        (NSApp.delegate as? AppDelegate)?.showSettingsWindow()
    }
}

/// Раздел «Записи» — прежний экран целиком: шкала или результаты поиска слева, карточка справа.
/// Поиск — в панели инструментов, ↑ / ↓ — по записям дня или недели.
private struct RecordingsSection: View {
    @EnvironmentObject var store: AppStore
    @ObservedObject var model: ShellModel
    @ObservedObject private var library = AppStore.shared.library
    @State private var keyMonitor: Any?

    var body: some View {
        HSplitView {
            Group {
                if model.recordingsQuery.trimmingCharacters(in: .whitespaces).count >= 2 {
                    SearchResultsPane(query: model.recordingsQuery, selectedSessionID: $model.selectedRecordingID)
                } else {
                    TimelinePane(mode: $model.timelineMode, anchorDate: $model.timelineAnchor,
                                 selectedSessionID: $model.selectedRecordingID)
                }
            }
            .frame(minWidth: 420, idealWidth: 540)

            Group {
                if let id = model.selectedRecordingID,
                   let session = library.sessions.first(where: { $0.id == id }) {
                    SessionDetailView(session: session, onDeleted: { model.selectedRecordingID = nil })
                } else {
                    ContentUnavailableView(
                        L("select.title"),
                        systemImage: "waveform",
                        description: Text(L("select.desc"))
                    )
                }
            }
            .frame(minWidth: 340, maxWidth: .infinity, maxHeight: .infinity)
        }
        .background(Palette.paper)
        .overlay(alignment: .top) { Palette.line.frame(height: 1) }
        .onAppear(perform: installKeyMonitor)
        .onDisappear {
            if let keyMonitor { NSEvent.removeMonitor(keyMonitor) }
            keyMonitor = nil
        }
    }

    private func installKeyMonitor() {
        guard keyMonitor == nil else { return }
        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [model] event in
            // Только главное окно, без дровера и не во время ввода текста.
            guard event.window?.identifier == AppDelegate.mainWindowID, model.drawerTop == nil,
                  !(event.window?.firstResponder is NSTextView) else { return event }
            switch event.keyCode {
            case 125: // ↓
                moveSelection(1)
                return nil
            case 126: // ↑
                moveSelection(-1)
                return nil
            default:
                return event
            }
        }
    }

    private func moveSelection(_ delta: Int) {
        let cal = Calendar.current
        let visible: [Session]
        if model.timelineMode == .day {
            visible = store.library.sessions(onDay: model.timelineAnchor).sorted { $0.start < $1.start }
        } else {
            guard let week = cal.dateInterval(of: .weekOfYear, for: model.timelineAnchor) else { return }
            visible = store.library.sessions
                .filter { week.contains($0.start) }
                .sorted { $0.start < $1.start }
        }
        guard !visible.isEmpty else { return }
        guard let currentID = model.selectedRecordingID,
              let index = visible.firstIndex(where: { $0.id == currentID }) else {
            model.selectedRecordingID = (delta > 0 ? visible.first : visible.last)?.id
            return
        }
        let next = index + delta
        if visible.indices.contains(next) {
            model.selectedRecordingID = visible[next].id
        }
    }
}

/// Левая панель в режиме поиска: результаты по всем транскриптам.
struct SearchResultsPane: View {
    @EnvironmentObject var store: AppStore
    @ObservedObject private var library = AppStore.shared.library
    let query: String
    @Binding var selectedSessionID: String?

    @State private var results: [TranscriptSearch.Result] = []

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text(L("search.results")).font(.headline)
                Spacer()
                Text("\(results.count)").foregroundStyle(.secondary)
            }
            .padding(10)
            Divider()
            if results.isEmpty {
                ContentUnavailableView.search(text: query)
            } else {
                List(results, selection: $selectedSessionID) { result in
                    VStack(alignment: .leading, spacing: 3) {
                        HStack {
                            Text(result.start, format: .dateTime.day().month().hour().minute())
                                .font(.callout.bold())
                            Spacer()
                            Text("\(result.matchCount)×").font(.caption).foregroundStyle(.secondary)
                        }
                        Text(result.snippet).font(.caption).foregroundStyle(.secondary).lineLimit(2)
                    }
                    .padding(.vertical, 2)
                    .tag(result.sessionID)
                }
            }
        }
        .onAppear(perform: run)
        .onChange(of: query) { run() }
    }

    private func run() {
        results = TranscriptSearch.search(query, in: store.library.sessions)
    }
}
