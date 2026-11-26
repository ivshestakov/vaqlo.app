import Foundation

/// Какой копии Vaqlo можно работать. Обычная сборка и тестовая («Vaqlo Dev») пишут
/// встречи в одну папку: две копии рядом записывают одну встречу в одни и те же файлы.
/// Поэтому на Mac работает одна копия, а тестовая всегда уступает обычной.
/// Здесь только решение; процессы собирает и действия выполняет приложение.
public enum InstancePolicy {
    public enum Variant: Sendable, Equatable {
        case release, dev

        public static let releaseBundleID = "com.vaqlo.recorder"
        public static let devBundleID = "com.vaqlo.recorder.dev"

        public init?(bundleID: String?) {
            switch bundleID {
            case Self.releaseBundleID: self = .release
            case Self.devBundleID: self = .dev
            default: return nil
            }
        }

        public var bundleID: String {
            switch self {
            case .release: Self.releaseBundleID
            case .dev: Self.devBundleID
            }
        }
    }

    /// Другая работающая копия Vaqlo (не мы).
    public struct Peer: Sendable, Equatable {
        public let variant: Variant
        public let pid: Int32

        public init(variant: Variant, pid: Int32) {
            self.variant = variant
            self.pid = pid
        }
    }

    public enum Decision: Sendable, Equatable {
        /// Других копий нет — работаем.
        case run
        /// Та же сборка уже работает: показать её и выйти.
        case yieldToSameVariant(pid: Int32)
        /// Тестовая сборка при работающем обычном Vaqlo: объяснить и выйти.
        case refuseBecauseReleaseRuns
        /// Обычный Vaqlo при работающей тестовой: попросить её завершиться, потом работать.
        case stopDevThenRun(pids: [Int32])
    }

    /// Решение при запуске. `peers` — уже без нашего процесса.
    public static func decide(me: Variant, peers: [Peer]) -> Decision {
        if let same = peers.first(where: { $0.variant == me }) {
            return .yieldToSameVariant(pid: same.pid)
        }
        let others = peers.filter { $0.variant != me }
        guard !others.isEmpty else { return .run }
        switch me {
        case .dev: return .refuseBecauseReleaseRuns
        case .release: return .stopDevThenRun(pids: others.map(\.pid))
        }
    }

    /// Решение во время работы: запустилась копия `launched`. Уступает только тестовая сборка.
    public static func shouldYield(me: Variant, launched: Variant) -> Bool {
        me == .dev && launched == .release
    }
}
