import Foundation

/// Какая это сборка: обычная (релизы, Sparkle, автозапуск, Control Center) или
/// тестовая «Vaqlo Dev» из `scripts/build_dev.sh` — свой bundle id, без агента
/// автозапуска, без Control Center и без обновлений. Данные у обеих общие.
enum BuildVariant {
    /// Неизвестный bundle id (запуск бинаря без бандла) считаем тестовой сборкой:
    /// она ничего не регистрирует в системе и уступает обычной.
    static let current = InstancePolicy.Variant(bundleID: Bundle.main.bundleIdentifier) ?? .dev

    static var isDev: Bool { current == .dev }

    private static let seededKey = "devSeededFromRelease"

    /// Тестовая сборка при первом запуске берёт настройки обычного Vaqlo (язык, модели,
    /// политики приложений) — у неё свой домен UserDefaults.
    /// Не переносим: метку сбоя, состояние Sparkle и пройденный онбординг — разрешения
    /// macOS (календарь, универсальный доступ) у тестовой сборки свои, их спрашивает онбординг.
    static func seedDefaultsFromReleaseIfNeeded() {
        guard isDev else { return }
        let defaults = UserDefaults.standard
        guard !defaults.bool(forKey: seededKey) else { return }
        let release = defaults.persistentDomain(forName: InstancePolicy.Variant.releaseBundleID) ?? [:]
        let skipped: Set<String> = [CrashGuard.markerKey, SettingsKeys.onboardingDone]
        let copied = release.filter { !skipped.contains($0.key) && !$0.key.hasPrefix("SU") }
        copied.forEach { defaults.set($0.value, forKey: $0.key) }
        defaults.set(true, forKey: seededKey)
        NSLog("BuildVariant: перенесено настроек из обычного Vaqlo: \(copied.count)")
    }
}
