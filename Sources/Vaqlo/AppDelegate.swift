import AppKit
import Combine
import SwiftUI
import UserNotifications

/// Menu bar иконка (левый клик — окно, правый — меню), окна приложения, хоткей.
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate, UNUserNotificationCenterDelegate {
    private var statusItem: NSStatusItem?
    private var mainWindow: NSWindow?
    private var settingsWindow: NSWindow?
    private var onboardingWindow: NSWindow?
    private var galleryWindow: NSWindow?
    private var cancellables: Set<AnyCancellable> = []

    func applicationDidFinishLaunching(_ notification: Notification) {
        let crashedLastTime = CrashGuard.markLaunchDetectingCrash()
        BundledFonts.register()
        AppearanceMode.apply()

        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        statusItem = item
        if let button = item.button {
            button.target = self
            button.action = #selector(statusItemClicked)
            button.sendAction(on: [.leftMouseUp, .rightMouseUp])
        }

        AppStore.shared.registerHotKey()
        Notifier.configure(delegate: self)
        if !BuildVariant.isDev {
            _ = Updater.shared  // запускает автопроверку обновлений
        }
        SingleInstance.startYieldWatcher()

        AppStore.shared.$isRecording
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in self?.updateIcon() }
            .store(in: &cancellables)

        // Эмодзи иконки могли поменять в настройках.
        NotificationCenter.default.addObserver(
            forName: UserDefaults.didChangeNotification, object: nil, queue: .main
        ) { [weak self] _ in
            Task { @MainActor in self?.updateIcon() }
        }

        updateIcon()

        if crashedLastTime {
            Notifier.show(title: L("notif.restarted.title"), body: L("notif.restarted.body"))
        }

        // sra4 — обычное приложение: значок в Dock и ⌘-Tab всегда, окна ведут себя как у всех.
        installMainMenu()
        if !UserDefaults.standard.bool(forKey: SettingsKeys.onboardingDone) {
            CrashGuard.enableByDefaultForNewInstall()  // до онбординга: его шаг покажет «включено»
            showOnboarding()
        } else if !launchedAsLoginItem {
            showMainWindow()  // при входе в систему окно не открываем — только значок в Dock и строке меню
        }
    }

    /// Запустили при входе в систему, а не руками.
    private var launchedAsLoginItem: Bool {
        guard let event = NSAppleEventManager.shared().currentAppleEvent,
              event.eventID == kAEOpenApplication else { return false }
        return event.paramDescriptor(forKeyword: keyAEPropData)?.enumCodeValue == keyAELaunchedAsLogInItem
    }

    func showOnboarding() {
        if onboardingWindow == nil {
            let hosting = NSHostingController(rootView: LocalizedRoot {
                OnboardingView(onClose: { [weak self] in
                    UserDefaults.standard.set(true, forKey: SettingsKeys.onboardingDone)
                    self?.onboardingWindow?.close()
                })
            })
            let window = NSWindow(contentViewController: hosting)
            window.title = "sra4"
            window.styleMask = [.titled, .closable]
            window.isReleasedWhenClosed = false
            window.center()
            onboardingWindow = window
        }
        onboardingWindow?.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    func applicationWillTerminate(_ notification: Notification) {
        AppStore.shared.recorder.stop()
        CrashGuard.markCleanShutdown()
    }

    // Тап по уведомлению / кнопке.
    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                didReceive response: UNNotificationResponse) async {
        let info = response.notification.request.content.userInfo
        let bundleID = info["bundleID"] as? String ?? ""
        let name = info["name"] as? String ?? ""

        switch response.actionIdentifier {
        case Notifier.actionAlways:
            AppStore.shared.applyFirstSeenChoice(bundleID: bundleID, name: name, policy: .auto)
        case Notifier.actionAsk:
            AppStore.shared.applyFirstSeenChoice(bundleID: bundleID, name: name, policy: .ask)
        case Notifier.actionNever:
            AppStore.shared.applyFirstSeenChoice(bundleID: bundleID, name: name, policy: .never)
        case Notifier.recordAction:
            AppStore.shared.startRecordingFromNotification()
        case UNNotificationDefaultActionIdentifier:
            // Клик по самому баннеру пишет только у предложений «записать встречу»;
            // у «запись остановлена» или «перезапустились после сбоя» он начинал новую запись.
            let category = response.notification.request.content.categoryIdentifier
            if category == Notifier.recordCategory || category == Notifier.firstSeenCategory {
                AppStore.shared.startRecordingFromNotification()
            }
        default:
            break
        }
    }

    // Показывать баннер, даже когда приложение активно.
    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                willPresent notification: UNNotification) async -> UNNotificationPresentationOptions {
        [.banner, .sound]
    }

    private func updateIcon() {
        let defaults = UserDefaults.standard
        let key = AppStore.shared.isRecording ? SettingsKeys.recordingEmoji : SettingsKeys.idleEmoji
        let emoji = defaults.string(forKey: key)?.trimmingCharacters(in: .whitespaces) ?? ""
        // Тестовую сборку видно в строке меню, чтобы её не путали с обычной.
        let badge = BuildVariant.isDev ? "dev" : ""
        if emoji.isEmpty {
            statusItem?.button?.title = badge
            if !badge.isEmpty { statusItem?.button?.imagePosition = .imageLeading }
            statusItem?.button?.image = NSImage(
                systemSymbolName: AppStore.shared.isRecording ? "record.circle.fill" : "record.circle",
                accessibilityDescription: "sra4"
            )
        } else {
            statusItem?.button?.image = nil
            statusItem?.button?.title = badge.isEmpty ? emoji : "\(emoji) \(badge)"
        }
    }

    // MARK: - Клики по иконке

    @objc private func statusItemClicked() {
        let event = NSApp.currentEvent
        let isRightClick = event?.type == .rightMouseUp
            || event?.modifierFlags.contains(.control) == true
        if isRightClick {
            showMenu()
        } else {
            showMainWindow()
        }
    }

    private func showMenu() {
        let store = AppStore.shared
        let menu = NSMenu()

        let status = NSMenuItem(
            title: store.isRecording ? L("menu.recording") : L("menu.idle"),
            action: nil, keyEquivalent: ""
        )
        status.isEnabled = false
        menu.addItem(status)
        menu.addItem(.separator())

        let toggle = NSMenuItem(
            title: store.isRecording ? "\(L("menu.stop")) (\(store.hotKeyDescription))" : "\(L("menu.start")) (\(store.hotKeyDescription))",
            action: #selector(toggleRecording), keyEquivalent: ""
        )
        toggle.target = self
        menu.addItem(toggle)

        let openItem = NSMenuItem(title: L("menu.open"), action: #selector(openMain), keyEquivalent: "")
        openItem.target = self
        menu.addItem(openItem)

        menu.addItem(.separator())
        let settingsItem = NSMenuItem(title: L("menu.settings"), action: #selector(openSettings), keyEquivalent: ",")
        settingsItem.target = self
        menu.addItem(settingsItem)

        let helpItem = NSMenuItem(title: L("menu.help"), action: #selector(openOnboarding), keyEquivalent: "")
        helpItem.target = self
        menu.addItem(helpItem)

        let aboutItem = NSMenuItem(title: L("menu.about"), action: #selector(openAbout), keyEquivalent: "")
        aboutItem.target = self
        menu.addItem(aboutItem)

        if BuildVariant.isDev {
            // Только тестовая сборка, без перевода: экран для разработки.
            let galleryItem = NSMenuItem(title: "Витрина дизайн-системы…", action: #selector(openGallery), keyEquivalent: "")
            galleryItem.target = self
            menu.addItem(galleryItem)
        }

        if !BuildVariant.isDev {
            let updateItem = NSMenuItem(title: L("menu.checkUpdates"), action: #selector(checkUpdates), keyEquivalent: "")
            updateItem.target = self
            menu.addItem(updateItem)
        }

        let quitItem = NSMenuItem(title: L("menu.quit"), action: #selector(quit), keyEquivalent: "q")
        quitItem.target = self
        menu.addItem(quitItem)

        // Трюк: временно вешаем меню и кликаем — иконка показывает меню, затем снимаем,
        // чтобы левый клик продолжил открывать окно.
        statusItem?.menu = menu
        statusItem?.button?.performClick(nil)
        statusItem?.menu = nil
    }

    @objc private func toggleRecording() { AppStore.shared.toggleRecording() }
    @objc private func openMain() { showMainWindow() }
    @objc private func openSettings() { showSettingsWindow() }
    @objc private func openOnboarding() { showOnboarding() }
    @objc private func openGallery() { showGalleryWindow() }

    /// Стандартное окно «О программе»: имя и версия из Info.plist, в титрах — лицензии шрифтов.
    @objc private func openAbout() {
        let credits = NSAttributedString(
            string: L("about.fonts", FontCredits.families, FontCredits.license),
            attributes: [.font: NSFont.systemFont(ofSize: NSFont.smallSystemFontSize),
                         .foregroundColor: NSColor.secondaryLabelColor]
        )
        NSApp.activate(ignoringOtherApps: true)
        NSApp.orderFrontStandardAboutPanel(options: [.credits: credits])
    }
    @objc private func checkUpdates() { Updater.shared.checkForUpdates() }
    @objc private func quit() {
        AppStore.shared.recorder.stop()
        NSApp.terminate(nil)
    }

    // MARK: - Окна

    /// Главное окно узнаём по идентификатору, а не по заголовку: заголовок — это имя приложения.
    static let mainWindowID = NSUserInterfaceItemIdentifier("main")

    func showMainWindow() {
        if mainWindow == nil {
            let hosting = NSHostingController(rootView: LocalizedRoot {
                MainView().environmentObject(AppStore.shared)
            })
            // Размер окна задаёт само окно, а не содержимое: иначе SwiftUI подгоняет его под минимум вида.
            hosting.sizingOptions = []
            let window = NSWindow(contentViewController: hosting)
            window.title = "sra4"
            window.identifier = Self.mainWindowID
            // Заголовок прозрачный, содержимое под ним: кнопки окна — над боковой панелью,
            // панель инструментов раздела рисует sra4 (стиль H, план M7 · шаг 3).
            window.styleMask = [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView]
            window.titlebarAppearsTransparent = true
            window.titleVisibility = .hidden
            window.contentMinSize = NSSize(width: 980, height: 600)
            window.isReleasedWhenClosed = false
            window.delegate = self
            window.setContentSize(Self.defaultMainSize)
            window.center()
            window.setFrameAutosaveName("main")  // дальше — прежние размер и место
            window.setFrameUsingName("main")
            mainWindow = window
        }
        if mainWindow?.isMiniaturized == true { mainWindow?.deminiaturize(nil) }
        installMainMenu()  // язык мог смениться
        mainWindow?.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
        AppStore.shared.library.rescan()
    }

    private static let defaultMainSize = NSSize(width: 1240, height: 780)

    // Клик по значку в Dock, когда окно свёрнуто или спрятано.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        showMainWindow()
        return false
    }

    /// Главное меню. Без меню «Правка» не работают ⌘C / ⌘V в полях. Пересобирается при каждом
    /// открытии окна: язык мог смениться.
    private func installMainMenu() {
        let main = NSMenu()

        let appMenu = NSMenu()
        appMenu.addItem(withTitle: L("menu.about"), action: #selector(openAbout), keyEquivalent: "").target = self
        appMenu.addItem(.separator())
        appMenu.addItem(withTitle: L("menu.settings"), action: #selector(openSettings), keyEquivalent: ",").target = self
        appMenu.addItem(.separator())
        appMenu.addItem(withTitle: L("mainmenu.hide"), action: #selector(NSApplication.hide(_:)), keyEquivalent: "h")
        let hideOthers = appMenu.addItem(withTitle: L("mainmenu.hideOthers"),
                                         action: #selector(NSApplication.hideOtherApplications(_:)), keyEquivalent: "h")
        hideOthers.keyEquivalentModifierMask = [.command, .option]
        appMenu.addItem(withTitle: L("mainmenu.showAll"), action: #selector(NSApplication.unhideAllApplications(_:)),
                        keyEquivalent: "")
        appMenu.addItem(.separator())
        appMenu.addItem(withTitle: L("menu.quit"), action: #selector(quit), keyEquivalent: "q").target = self
        main.addItem(submenu: appMenu, title: "sra4")

        let edit = NSMenu(title: L("mainmenu.edit"))
        edit.addItem(withTitle: L("mainmenu.undo"), action: Selector(("undo:")), keyEquivalent: "z")
        let redo = edit.addItem(withTitle: L("mainmenu.redo"), action: Selector(("redo:")), keyEquivalent: "z")
        redo.keyEquivalentModifierMask = [.command, .shift]
        edit.addItem(.separator())
        edit.addItem(withTitle: L("mainmenu.cut"), action: #selector(NSText.cut(_:)), keyEquivalent: "x")
        edit.addItem(withTitle: L("mainmenu.copy"), action: #selector(NSText.copy(_:)), keyEquivalent: "c")
        edit.addItem(withTitle: L("mainmenu.paste"), action: #selector(NSText.paste(_:)), keyEquivalent: "v")
        edit.addItem(withTitle: L("mainmenu.selectAll"), action: #selector(NSText.selectAll(_:)), keyEquivalent: "a")
        main.addItem(submenu: edit, title: edit.title)

        let windowMenu = NSMenu(title: L("mainmenu.window"))
        windowMenu.addItem(withTitle: L("mainmenu.minimize"), action: #selector(NSWindow.performMiniaturize(_:)), keyEquivalent: "m")
        windowMenu.addItem(withTitle: L("mainmenu.zoom"), action: #selector(NSWindow.performZoom(_:)), keyEquivalent: "")
        windowMenu.addItem(withTitle: L("mainmenu.close"), action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w")
        main.addItem(submenu: windowMenu, title: windowMenu.title)
        NSApp.windowsMenu = windowMenu

        NSApp.mainMenu = main
    }

    func showSettingsWindow() {
        if settingsWindow == nil {
            let hosting = NSHostingController(rootView: LocalizedRoot {
                SettingsView().environmentObject(AppStore.shared)
            })
            let window = NSWindow(contentViewController: hosting)
            window.title = L("set.title")
            window.styleMask = [.titled, .closable]
            window.isReleasedWhenClosed = false
            window.center()
            settingsWindow = window
        }
        settingsWindow?.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    func showGalleryWindow() {
        if galleryWindow == nil {
            let window = NSWindow(contentViewController: NSHostingController(rootView: ThemeGallery()))
            window.title = "sra4 · дизайн-система"
            window.setContentSize(NSSize(width: 1280, height: 860))
            window.styleMask = [.titled, .closable, .miniaturizable, .resizable]
            window.isReleasedWhenClosed = false
            window.center()
            galleryWindow = window
        }
        galleryWindow?.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }
}
