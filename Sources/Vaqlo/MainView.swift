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
        // Календарь при каждом показе окна — на сегодня, кроме короткой отлучки после листания.
        .onReceive(NotificationCenter.default.publisher(for: NSWindow.didBecomeKeyNotification)) { note in
            if Self.isMainWindow(note) { model.windowBecameKey() }
        }
        .onReceive(NotificationCenter.default.publisher(for: NSWindow.didResignKeyNotification)) { note in
            if Self.isMainWindow(note) { model.windowResignedKey() }
        }
        .onReceive(NotificationCenter.default.publisher(for: NSWindow.willCloseNotification)) { note in
            if Self.isMainWindow(note) { model.windowClosed() }
        }
    }

    private static func isMainWindow(_ note: Notification) -> Bool {
        (note.object as? NSWindow)?.identifier == AppDelegate.mainWindowID
    }

    // MARK: - Панель инструментов

    @ViewBuilder
    private var toolbar: some View {
        switch model.section {
        case .today:
            ShellToolbar(title: L("side.today"), subtitle: ShellLiveData.todaySubtitle(Date())) {
                recordButton
            }
        case .calendar:
            ShellToolbar(title: L("nav.calendar"),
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
        case .calendar:
            CalendarSection(model: model)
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

/// Раздел «Календарь»: сетка дня, недели, месяца или года на всю ширину; по клику на встречу
/// или запись справа открывается панель подробностей. Поиск по транскриптам — в панели
/// инструментов, результаты — на месте сетки. ← / → — листать, ↑ / ↓ — по записям отрезка, Esc — закрыть панель.
private struct CalendarSection: View {
    @EnvironmentObject var store: AppStore
    @ObservedObject var model: ShellModel
    @ObservedObject private var library = AppStore.shared.library
    @ObservedObject private var feed = CalendarFeed.shared
    @AppStorage(SettingsKeys.calendarOnTimeline) private var showCalendar = true
    @State private var keyMonitor: Any?

    private var isSearching: Bool { model.recordingsQuery.trimmingCharacters(in: .whitespaces).count >= 2 }

    var body: some View {
        HStack(spacing: 0) {
            Group {
                if isSearching {
                    SearchResultsPane(query: model.recordingsQuery, selectedSessionID: selectedRecordingID)
                } else {
                    TimelineView(.everyMinute) { context in
                        CalendarCanvas(mode: $model.calendarMode, anchor: model.calendarAnchor,
                                       data: data(now: context.date), now: context.date,
                                       selection: $model.calendarSelection,
                                       onNavigate: { model.navigate(to: $0, mode: $1) })
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            if let selection = model.calendarSelection {
                Palette.line.frame(width: 1)
                CalendarInspector(selection: selection,
                                  onSelect: { model.calendarSelection = $0 },
                                  onClose: { model.calendarSelection = nil })
                    .frame(width: 440)
                    .transition(.move(edge: .trailing))
            }
        }
        .background(Palette.paper)
        .overlay(alignment: .top) { Palette.line.frame(height: 1) }
        .onAppear(perform: installKeyMonitor)
        .onDisappear {
            if let keyMonitor { NSEvent.removeMonitor(keyMonitor) }
            keyMonitor = nil
        }
    }

    private var selectedRecordingID: Binding<String?> {
        Binding(
            get: {
                if case .recording(let id) = model.calendarSelection { return id }
                return nil
            },
            set: { model.calendarSelection = $0.map(CalendarSelection.recording) }
        )
    }

    private func data(now: Date) -> CalendarData {
        let feed = self.feed
        let show = showCalendar
        _ = feed.revision  // перерисовка, когда календарь поменялся
        return CalendarData(
            events: { show ? feed.events(on: $0) : [] },
            meetingCounts: { show ? feed.meetingCounts(in: $0) : [:] },
            recordings: library.sessions.map { CalendarRecording($0, now: now) })
    }

    private func installKeyMonitor() {
        guard keyMonitor == nil else { return }
        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [model] event in
            // Только главное окно, без дровера и не во время ввода текста.
            guard event.window?.identifier == AppDelegate.mainWindowID, model.drawerTop == nil,
                  !(event.window?.firstResponder is NSTextView),
                  event.modifierFlags.intersection([.command, .option, .control]).isEmpty else { return event }
            switch event.keyCode {
            case 123: // ←
                model.navigate(to: CalendarNav.shift(model.calendarAnchor, mode: model.calendarMode, by: -1))
                return nil
            case 124: // →
                model.navigate(to: CalendarNav.shift(model.calendarAnchor, mode: model.calendarMode, by: 1))
                return nil
            case 125: // ↓
                moveSelection(1)
                return nil
            case 126: // ↑
                moveSelection(-1)
                return nil
            case 53 where model.calendarSelection != nil: // Esc
                model.calendarSelection = nil
                return nil
            default:
                return event
            }
        }
    }

    /// ↑ / ↓ — по записям видимого отрезка (день, неделя, месяц, год).
    private func moveSelection(_ delta: Int) {
        let interval = CalendarNav.interval(for: model.calendarAnchor, mode: model.calendarMode)
        let visible = library.sessions.filter { interval.contains($0.start) }.sorted { $0.start < $1.start }
        guard !visible.isEmpty else { return }
        let currentID: String? = switch model.calendarSelection {
        case .recording(let id): id
        case .meeting(let id): visible.first { $0.meetingEventID == id }?.id
        case nil: nil
        }
        guard let currentID, let index = visible.firstIndex(where: { $0.id == currentID }) else {
            model.calendarSelection = (delta > 0 ? visible.first : visible.last).map { .recording($0.id) }
            return
        }
        let next = index + delta
        if visible.indices.contains(next) {
            model.calendarSelection = .recording(visible[next].id)
        }
    }
}

/// Панель подробностей справа. Запись (или встреча с записью) — карточка записи целиком:
/// встреча, участники, плеер, итоги, транскрипт. Встреча без записи — встреча, как в дровере.
private struct CalendarInspector: View {
    let selection: CalendarSelection
    let onSelect: (CalendarSelection) -> Void
    let onClose: () -> Void
    @ObservedObject private var library = AppStore.shared.library
    @State private var eventData: DrawerData?

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: Space.s8) {
                if siblings.count > 1 { recordingPicker }
                Spacer()
                IconButton(L("cal.close"), systemImage: "xmark", action: onClose)
            }
            .padding(.horizontal, Space.s12)
            .padding(.vertical, Space.s6)
            content
        }
        .frame(maxHeight: .infinity, alignment: .top)
        .background(Palette.panel)
    }

    /// Какую запись показать: выбранную или самую свежую запись выбранной встречи.
    private var shownSession: Session? {
        switch selection {
        case .meeting(let id):
            library.sessions.filter { $0.meetingEventID == id }.max { $0.start < $1.start }
        case .recording(let id):
            library.sessions.first { $0.id == id }
        }
    }

    /// Все записи той же встречи (по времени) — для переключателя.
    private var siblings: [Session] {
        guard let eventID = shownSession?.meetingEventID else { return [] }
        return library.sessions.filter { $0.meetingEventID == eventID }.sorted { $0.start < $1.start }
    }

    @ViewBuilder
    private var content: some View {
        if let session = shownSession {
            SessionDetailView(session: session, onDeleted: onClose)
                .id(session.id)
        } else if case .meeting(let id) = selection {
            ScrollView {
                VStack(alignment: .leading, spacing: Space.s14) {
                    DrawerBody(data: eventData,
                               onPush: { item in
                                   if case .recording(let recID) = item { onSelect(.recording(recID)) }
                               },
                               onJoin: { NSWorkspace.shared.open($0) })
                }
                .padding(Space.s20)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .task(id: id) {
                eventData = nil
                eventData = await DrawerData.load(.event(id), sessions: library.sessions)
            }
        } else {
            ContentUnavailableView(L("cal.empty.title"), systemImage: "calendar")
        }
    }

    /// Несколько записей одной встречи: переключатель по времени начала.
    private var recordingPicker: some View {
        HStack(spacing: Space.s4) {
            ForEach(siblings) { session in
                Button(CalendarFormat.time(session.start)) { onSelect(.recording(session.id)) }
                    .buttonStyle(LabelButtonStyle(session.id == shownSession?.id ? .primary : .ghost))
            }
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
