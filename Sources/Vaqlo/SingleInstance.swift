import AppKit

/// Один Vaqlo на Mac (правила — `InstancePolicy`). Две копии рядом записывают одну
/// встречу в одни и те же файлы: так случилось, когда клик по уведомлению тестовой
/// сборки с тем же bundle id поднял обычную.
@MainActor
enum SingleInstance {
    /// Первым делом в main.swift, до редиректа через launchd. Может завершить процесс.
    static func enforceAtLaunch() {
        let me = BuildVariant.current
        var others = peers()

        // Ребёнок launchd: редиректор той же сборки ещё жив — он ждёт нашего спавна
        // и выйдет сам за доли секунды. Кто остался дольше 5 с — настоящая вторая копия.
        if ProcessInfo.processInfo.environment["VAQLO_LAUNCHD"] != nil {
            let deadline = Date().addingTimeInterval(5)
            while others.contains(where: { $0.variant == me }), Date() < deadline {
                usleep(100_000)
                others = peers()
            }
        }

        switch InstancePolicy.decide(me: me, peers: others) {
        case .run:
            return
        case .yieldToSameVariant(let pid):
            // Для ребёнка launchd код 0 — штатный выход: KeepAlive не перезапустит.
            NSLog("SingleInstance: эта сборка уже работает (pid \(pid)) — выходим")
            NSRunningApplication(processIdentifier: pid)?.activate()
            exit(0)
        case .refuseBecauseReleaseRuns:
            NSLog("SingleInstance: работает обычный Vaqlo — тестовая сборка не запускается")
            showRefusal()
            exit(0)
        case .stopDevThenRun(let pids):
            // SIGTERM тестовая сборка обрабатывает штатно: закрывает запись и выходит.
            NSLog("SingleInstance: закрываем тестовую сборку (\(pids.count))")
            pids.forEach { kill($0, SIGTERM) }
            guard waitForExit(pids, seconds: 10) else {
                NSLog("SingleInstance: тестовая сборка не закрылась — не запускаемся рядом")
                exit(0)
            }
        }
    }

    /// Тестовая сборка во время работы: запустился обычный Vaqlo — закрываем запись и выходим.
    /// Нужно, пока релиз (0.1.10) сам о тестовой сборке не знает. Уведомление о запуске
    /// приходит не всегда (например, редиректор выходит до конца запуска), поэтому есть и опрос.
    static func startYieldWatcher() {
        guard BuildVariant.isDev else { return }
        NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didLaunchApplicationNotification, object: nil, queue: .main
        ) { note in
            let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication
            guard let launched = InstancePolicy.Variant(bundleID: app?.bundleIdentifier) else { return }
            MainActor.assumeIsolated {
                if InstancePolicy.shouldYield(me: BuildVariant.current, launched: launched) { yield() }
            }
        }
        Timer.scheduledTimer(withTimeInterval: 10, repeats: true) { _ in
            MainActor.assumeIsolated {
                if peers().contains(where: { InstancePolicy.shouldYield(me: BuildVariant.current, launched: $0.variant) }) {
                    yield()
                }
            }
        }
    }

    private static var yielding = false

    private static func yield() {
        guard !yielding else { return }
        yielding = true
        NSLog("SingleInstance: запустился обычный Vaqlo — тестовая сборка уступает")
        AppStore.shared.recorder.stop()
        Notifier.show(title: L("dev.yield.title"), body: L("dev.yield.body"))
        // Пауза, чтобы уведомление успело уйти.
        DispatchQueue.main.asyncAfter(deadline: .now() + 1) { NSApp.terminate(nil) }
    }

    /// Работающие копии Vaqlo, кроме нашего процесса.
    private static func peers() -> [InstancePolicy.Peer] {
        let me = getpid()
        return [InstancePolicy.Variant.release, .dev].flatMap { variant in
            NSRunningApplication.runningApplications(withBundleIdentifier: variant.bundleID)
                .filter { $0.processIdentifier != me && isAlive($0.processIdentifier) }
                .map { InstancePolicy.Peer(variant: variant, pid: $0.processIdentifier) }
        }
    }

    private static func isAlive(_ pid: pid_t) -> Bool {
        kill(pid, 0) == 0 || errno == EPERM
    }

    private static func waitForExit(_ pids: [pid_t], seconds: TimeInterval) -> Bool {
        let deadline = Date().addingTimeInterval(seconds)
        while pids.contains(where: isAlive) {
            guard Date() < deadline else { return false }
            usleep(100_000)
        }
        return true
    }

    /// До `app.run()`: своё окно, без меню и иконки в доке.
    private static func showRefusal() {
        let app = NSApplication.shared
        app.setActivationPolicy(.accessory)
        app.activate(ignoringOtherApps: true)
        let alert = NSAlert()
        alert.messageText = L("dev.refuse.title")
        alert.informativeText = L("dev.refuse.body")
        alert.addButton(withTitle: "OK")
        alert.runModal()
    }
}
