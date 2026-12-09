import AppKit

// Только тестовая сборка: снимки витрины дизайн-системы в PNG, без интерфейса.
if BuildVariant.isDev, let flag = CommandLine.arguments.firstIndex(of: "--render-theme-gallery"),
   CommandLine.arguments.indices.contains(flag + 1) {
    let folder = URL(fileURLWithPath: CommandLine.arguments[flag + 1])
    do {
        try MainActor.assumeIsolated { try ThemeGallery.render(to: folder) }
        exit(0)
    } catch {
        FileHandle.standardError.write(Data("\(error.localizedDescription)\n".utf8))
        exit(1)
    }
}

// Только тестовая сборка: снимки оболочки с выдуманными данными в PNG, без интерфейса.
if BuildVariant.isDev, let flag = CommandLine.arguments.firstIndex(of: "--render-shell"),
   CommandLine.arguments.indices.contains(flag + 1) {
    let folder = URL(fileURLWithPath: CommandLine.arguments[flag + 1])
    do {
        try MainActor.assumeIsolated { try ShellPreview.render(to: folder) }
        exit(0)
    } catch {
        FileHandle.standardError.write(Data("\(error.localizedDescription)\n".utf8))
        exit(1)
    }
}

// До создания UI: сначала — не работает ли уже другая копия Vaqlo (обычная или тестовая).
// Затем миграция login item → агент строго ПЕРЕД редиректом, иначе
// регистрация агента (RunAtLoad) поднимет вторую копию рядом с текущей.
// Затем: если агент включён, а нас запустили мимо launchd — перезапуститься
// через него (иначе KeepAlive не следит за процессом).
// Самое первое: старая установка Vaqlo.app переименовывает себя в sra4.app и перезапускается.
MainActor.assumeIsolated {
    BundleRename.renameIfNeeded()
    BuildVariant.seedDefaultsFromReleaseIfNeeded()
    SingleInstance.enforceAtLaunch()
    CrashGuard.migrateFromLoginItem()
    CrashGuard.redirectThroughLaunchdIfNeeded()
}

let app = NSApplication.shared
let delegate = MainActor.assumeIsolated { AppDelegate() }
app.delegate = delegate
// sra4 — обычное приложение: значок в Dock (его можно закрепить), ⌘-Tab и главное меню всегда.
app.setActivationPolicy(.regular)

// pkill/SIGTERM: штатно закрываем запись (финализация m4a + session.json), иначе
// текущий чанк остаётся нечитаемым.
signal(SIGTERM, SIG_IGN)
let sigtermSource = DispatchSource.makeSignalSource(signal: SIGTERM, queue: .main)
sigtermSource.setEventHandler {
    MainActor.assumeIsolated {
        AppStore.shared.recorder.stop()
        NSApp.terminate(nil)
    }
}
sigtermSource.resume()

app.run()
