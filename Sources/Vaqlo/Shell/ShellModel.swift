import Foundation

/// Раздел главного окна.
enum ShellSection: Hashable {
    case today
    case calendar
}

/// Что открыто в дровере справа.
enum DrawerItem: Hashable {
    case recording(String)
    case event(String)
}

/// Состояние оболочки: раздел, стек дровера, поиск и положение в календаре.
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
    @Published var calendarSelection: CalendarSelection?
    /// Режим запоминается между запусками: кто смотрит неделю, тот и откроет неделю.
    @Published var calendarMode: CalendarMode =
        CalendarMode(rawValue: UserDefaults.standard.string(forKey: ShellModel.modeKey) ?? "") ?? .week {
        didSet { UserDefaults.standard.set(calendarMode.rawValue, forKey: Self.modeKey) }
    }
    @Published private(set) var calendarAnchor = Date()

    private static let modeKey = "calendarMode"
    /// Пользователь ушёл листанием с сегодняшнего дня.
    private var navigatedAway = false
    /// Когда окно ушло на задний план; nil — окно на экране.
    private var awaySince: Date?
    /// Окно закрывали: при следующем показе — сегодня.
    private var wasClosed = false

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

    /// «Открыть запись»: раздел «Календарь», день записи, запись выбрана.
    func openRecording(id: String, start: Date) {
        calendarMode = .day
        navigate(to: start)
        calendarSelection = .recording(id)
        recordingsQuery = ""
        go(.calendar)
    }

    /// Пользователь листает календарь: другая дата и, возможно, другой режим.
    func navigate(to date: Date, mode: CalendarMode? = nil, now: Date = Date()) {
        if let mode { calendarMode = mode }
        calendarAnchor = date
        navigatedAway = !Calendar.current.isDate(date, inSameDayAs: now)
    }

    // MARK: - Окно ушло и вернулось

    func windowResignedKey(now: Date = Date()) {
        if awaySince == nil { awaySince = now }
    }

    func windowClosed() {
        wasClosed = true
    }

    /// Окно снова на экране: сегодня, кроме короткой отлучки после листания (`AnchorPolicy`).
    func windowBecameKey(now: Date = Date()) {
        defer {
            awaySince = nil
            wasClosed = false
        }
        guard AnchorPolicy.shouldReturnToToday(navigatedAway: navigatedAway, wasClosed: wasClosed,
                                               awaySince: awaySince, now: now) else { return }
        let showedOtherDay = !Calendar.current.isDate(calendarAnchor, inSameDayAs: now)
        calendarAnchor = now
        navigatedAway = false
        if wasClosed || showedOtherDay { calendarSelection = nil }
    }
}
