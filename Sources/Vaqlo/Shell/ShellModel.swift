import Foundation

/// Раздел главного окна. «Календарь» появится в M9.
enum ShellSection: Hashable {
    case today
    case recordings
}

/// Что открыто в дровере справа.
enum DrawerItem: Hashable {
    case recording(String)
    case event(String)
}

/// Состояние оболочки: раздел, стек дровера, поиск и положение на шкале записей.
/// Одно на окно; живёт, пока окно открыто.
@MainActor
final class ShellModel: ObservableObject {
    /// Глубже восьми шагов дровер не помнит: самый старый шаг выпадает.
    static let drawerDepth = 8

    @Published var section: ShellSection = .today {
        didSet { if section != oldValue { searchOpen = false } }
    }
    @Published private(set) var drawer: [DrawerItem] = []
    @Published var searchOpen = false
    @Published var recordingsQuery = ""
    @Published var selectedRecordingID: String?
    @Published var timelineMode: MainView.TimelineMode = .day
    @Published var timelineAnchor = Date()

    var drawerTop: DrawerItem? { drawer.last }
    var drawerPrevious: DrawerItem? { drawer.count > 1 ? drawer[drawer.count - 2] : nil }

    /// Переход в раздел закрывает дровер: под ним остаётся другой экран.
    func go(_ section: ShellSection) {
        closeDrawer()
        self.section = section
    }

    /// Открыть объект с экрана: новый дровер с одним шагом.
    func show(_ item: DrawerItem) {
        drawer = [item]
    }

    /// Открыть объект из дровера: шаг вглубь, «Назад» вернёт.
    func push(_ item: DrawerItem) {
        guard drawer.last != item else { return }
        drawer.append(item)
        if drawer.count > Self.drawerDepth { drawer.removeFirst(drawer.count - Self.drawerDepth) }
    }

    func back() {
        guard !drawer.isEmpty else { return }
        drawer.removeLast()
    }

    func closeDrawer() {
        if !drawer.isEmpty { drawer = [] }
    }

    /// «Открыть запись»: раздел «Записи», день записи на шкале, запись выбрана.
    func openRecording(id: String, start: Date) {
        timelineMode = .day
        timelineAnchor = start
        selectedRecordingID = id
        recordingsQuery = ""
        go(.recordings)
    }
}
