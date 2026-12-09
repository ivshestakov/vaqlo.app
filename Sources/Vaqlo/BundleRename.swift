import AppKit
import CoreServices

/// До 0.1.12 приложение лежало как Vaqlo.app, и Finder с Dock подписывали его «Vaqlo»:
/// локализованное имя macOS показывает, только если имя файла совпадает с именем приложения.
/// Sparkle обновляет бандл по старому пути, поэтому старые установки переименовываем сами:
/// один раз, при обычном запуске (в том числе после обновления), и перезапускаемся из sra4.app.
/// Агент автозапуска после этого перерегистрируется сам — `CrashGuard.redirectThroughLaunchdIfNeeded`
/// видит, что джоб по старому пути не спавнится.
@MainActor
enum BundleRename {
    static let oldName = "Vaqlo.app"
    static let newName = "sra4.app"

    /// Первым делом в main.swift. Может завершить процесс (после переименования).
    static func renameIfNeeded() {
        // Под launchd (вход в систему, KeepAlive) не трогаем: переименуем при обычном запуске.
        guard !BuildVariant.isDev,
              ProcessInfo.processInfo.environment["VAQLO_LAUNCHD"] == nil else { return }
        let old = Bundle.main.bundleURL
        guard old.lastPathComponent == oldName else { return }
        let folder = old.deletingLastPathComponent()
        let dest = folder.appendingPathComponent(newName)
        let fm = FileManager.default
        // Запуск из DMG или «карантинной» копии (App Translocation) — папка только для чтения.
        guard !fm.fileExists(atPath: dest.path), fm.isWritableFile(atPath: folder.path) else { return }
        do {
            try fm.moveItem(at: old, to: dest)
        } catch {
            NSLog("BundleRename: не удалось переименовать \(old.path): \(error.localizedDescription)")
            return
        }
        LSRegisterURL(dest as CFURL, true)
        NSLog("BundleRename: \(old.path) → \(dest.path), перезапуск")
        // Новый процесс — после нашего выхода, иначе SingleInstance примет его за вторую копию.
        let relaunch = Process()
        relaunch.executableURL = URL(fileURLWithPath: "/bin/sh")
        relaunch.arguments = ["-c", "sleep 1; /usr/bin/open \"$0\"", dest.path]
        do {
            try relaunch.run()
        } catch {
            NSLog("BundleRename: не удалось перезапуститься: \(error.localizedDescription)")
            return  // работаем дальше из уже переименованного бандла
        }
        exit(0)
    }
}
