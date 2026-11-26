import AppKit
import CoreText
import SwiftUI

// Дизайн-система sra4 в коде (стиль H «Терминал»). Значения — в Tokens.swift, его пишет
// scripts/gen_theme.py из Resources/Theme/tokens.json. Здесь — типы для этих значений,
// шрифты из бандла и оформление окон.

/// Цвет в sRGB: `RGBA(0x4E5D22)`, `RGBA(0x000000, alpha: 0.35)`.
struct RGBA {
    let red, green, blue, alpha: CGFloat

    init(_ hex: UInt32, alpha: CGFloat = 1) {
        red = CGFloat((hex >> 16) & 0xFF) / 255
        green = CGFloat((hex >> 8) & 0xFF) / 255
        blue = CGFloat(hex & 0xFF) / 255
        self.alpha = alpha
    }

    var nsColor: NSColor { NSColor(srgbRed: red, green: green, blue: blue, alpha: alpha) }
}

extension Color {
    /// Цвет токена: светлое или тёмное значение по оформлению, в котором рисуется вид.
    /// Каталог ассетов не нужен — сборка идёт через SwiftPM.
    static func token(_ name: String, light: RGBA, dark: RGBA) -> Color {
        let light = light.nsColor, dark = dark.nsColor
        return Color(nsColor: NSColor(name: "sra4.\(name)") { appearance in
            appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua ? dark : light
        })
    }
}

// MARK: - Тени

struct ShadowLayer {
    let x, y, blur, spread: CGFloat
    let color: Color
}

/// Тень из нескольких слоёв, как `box-shadow` в дизайн-системе.
struct ShadowStyle {
    let layers: [ShadowLayer]

    init(_ layers: [ShadowLayer]) { self.layers = layers }

    /// Та же тень, сдвинутая по вертикали: нажатая кнопка опускается, её тень становится короче.
    func shifted(y dy: CGFloat) -> ShadowStyle {
        ShadowStyle(layers.map { ShadowLayer(x: $0.x, y: $0.y + dy, blur: $0.blur, spread: $0.spread, color: $0.color) })
    }
}

extension View {
    /// Подложка компонента: заливка, обводка 1 pt и тень. Тень отбрасывает подложка,
    /// а не текст и иконки поверх неё. Заливка должна быть непрозрачной, если есть тень.
    func surface(_ fill: Color, border: Color = .clear, radius: CGFloat, shadow: ShadowStyle? = nil) -> some View {
        background {
            let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
            ZStack {
                // Каждый слой — своей копией фигуры: цепочка .shadow() затеняла бы предыдущие тени.
                ForEach(Array((shadow?.layers ?? []).enumerated()), id: \.offset) { _, layer in
                    if layer.spread > 0, layer.blur == 0, layer.x == 0, layer.y == 0 {
                        // Тонкая обводка снаружи (`0 0 0 0.5px`): половина линии уходит под заливку.
                        shape.stroke(layer.color, lineWidth: layer.spread * 2)
                    } else {
                        // CSS blur — диаметр размытия, у SwiftUI радиус вдвое меньше.
                        shape.fill(fill).shadow(color: layer.color, radius: layer.blur / 2, x: layer.x, y: layer.y)
                    }
                }
                shape.fill(fill)
                shape.strokeBorder(border, lineWidth: 1)
            }
        }
    }
}

// MARK: - Текст

/// Стиль текста дизайн-системы: семейство, кегль, высота строки, начертание, трекинг.
struct TypeStyle {
    let family: FontFamily
    let size: CGFloat
    let lineHeight: CGFloat
    let weight: Int
    let trackingEm: CGFloat
    /// Шрифт из бандла; если его нет (запуск без бандла) — системный того же начертания.
    let font: Font
    /// Зазор между строками, чтобы высота строки была как в токене.
    let lineSpacing: CGFloat

    init(family: FontFamily, size: CGFloat, lineHeight: CGFloat, weight: Int, trackingEm: CGFloat) {
        BundledFonts.register()  // до первого обращения к шрифтам, иначе запомнится системный
        self.family = family
        self.size = size
        self.lineHeight = lineHeight
        self.weight = weight
        self.trackingEm = trackingEm

        let postScriptName = "\(family.rawValue)-\(Self.faceName(weight))"
        let bundled = NSFont(name: postScriptName, size: size)
        let nsFont = bundled ?? .systemFont(ofSize: size, weight: Self.nsWeight(weight))
        font = bundled != nil
            ? .custom(postScriptName, fixedSize: size)
            : .system(size: size, weight: Self.swiftUIWeight(weight), design: family == .sans ? .default : .monospaced)
        lineSpacing = max(0, lineHeight - (nsFont.ascender - nsFont.descender + nsFont.leading))
    }

    var tracking: CGFloat { size * trackingEm }

    private static func faceName(_ weight: Int) -> String {
        switch weight {
        case ..<450: "Regular"
        case ..<550: "Medium"
        case ..<650: "SemiBold"
        default: "Bold"
        }
    }

    private static func nsWeight(_ weight: Int) -> NSFont.Weight {
        switch faceName(weight) {
        case "Medium": .medium
        case "SemiBold": .semibold
        case "Bold": .bold
        default: .regular
        }
    }

    private static func swiftUIWeight(_ weight: Int) -> Font.Weight {
        switch faceName(weight) {
        case "Medium": .medium
        case "SemiBold": .semibold
        case "Bold": .bold
        default: .regular
        }
    }
}

extension View {
    /// Шрифт, межстрочный зазор и трекинг из стиля текста дизайн-системы.
    func typeStyle(_ style: TypeStyle) -> some View {
        font(style.font).lineSpacing(style.lineSpacing).tracking(style.tracking)
    }
}

/// Шрифты sra4 из бандла (`Contents/Resources/Fonts`, лицензии OFL рядом).
enum BundledFonts {
    /// Регистрирует шрифты для этого процесса. Повторные вызовы ничего не делают.
    static func register() { _ = registered }

    private static let registered: Bool = {
        let urls = Bundle.main.urls(forResourcesWithExtension: "ttf", subdirectory: "Fonts") ?? []
        guard !urls.isEmpty else {
            NSLog("BundledFonts: шрифтов в бандле нет — интерфейс со системными шрифтами")
            return false
        }
        var registeredCount = 0
        for url in urls {
            var error: Unmanaged<CFError>?
            if CTFontManagerRegisterFontsForURL(url as CFURL, .process, &error) {
                registeredCount += 1
            } else {
                let reason = error?.takeRetainedValue().localizedDescription ?? "?"
                NSLog("BundledFonts: не зарегистрирован \(url.lastPathComponent): \(reason)")
            }
        }
        return registeredCount > 0
    }()
}

/// Лицензии шрифтов для окна «О sra4».
enum FontCredits {
    static let families = "IBM Plex Sans, IBM Plex Mono © IBM Corp. · Pixelify Sans © The Pixelify Sans Project Authors"
    static let license = "SIL Open Font License 1.1"
}

// MARK: - Оформление

/// Оформление окон: как в системе, светлое или тёмное. Применяется ко всему приложению.
enum AppearanceMode: String, CaseIterable, Identifiable {
    case system, light, dark

    var id: String { rawValue }

    var title: String {
        switch self {
        case .system: L("set.look.system")
        case .light: L("set.look.light")
        case .dark: L("set.look.dark")
        }
    }

    static var current: AppearanceMode {
        UserDefaults.standard.string(forKey: SettingsKeys.appearance).flatMap(AppearanceMode.init) ?? .system
    }

    @MainActor static func apply(_ mode: AppearanceMode = current) {
        NSApp.appearance = switch mode {
        case .system: nil
        case .light: NSAppearance(named: .aqua)
        case .dark: NSAppearance(named: .darkAqua)
        }
    }
}

// Ключи окружения без макроса `@Entry`: его плагин есть только в Xcode, а приложение
// собирается и одними Command Line Tools.
private struct OnInverseKey: EnvironmentKey { static let defaultValue = false }
private struct UnderScrimKey: EnvironmentKey { static let defaultValue = false }
private struct IsSnapshotKey: EnvironmentKey { static let defaultValue = false }

extension EnvironmentValues {
    /// Вид лежит на инверсной подложке `inv` (VIP-карточка, выбранная строка): метки,
    /// аватары и кнопки-призраки берут инверсные цвета.
    var onInverse: Bool {
        get { self[OnInverseKey.self] }
        set { self[OnInverseKey.self] = newValue }
    }

    /// Вид под затемнением дровера или листа: он выключен, но кнопки не бледнеют,
    /// чтобы экран под размытием не менялся.
    var underScrim: Bool {
        get { self[UnderScrimKey.self] }
        set { self[UnderScrimKey.self] = newValue }
    }

    /// Вид рисуется в картинку (`ImageRenderer`, снимки для проверки): системные виды AppKit —
    /// прокрутка, поля — там не рисуются, их заменяют простые.
    var isSnapshot: Bool {
        get { self[IsSnapshotKey.self] }
        set { self[IsSnapshotKey.self] = newValue }
    }
}

/// Прокрутка, которая в снимке становится обычной колонкой: `ImageRenderer` не рисует `ScrollView`.
struct LiveScrollView<Content: View>: View {
    @Environment(\.isSnapshot) private var isSnapshot
    @ViewBuilder let content: Content

    var body: some View {
        if isSnapshot {
            // Длинное содержимое не раздвигает снимок: обрезается по высоте, как видимая часть прокрутки.
            Color.clear
                .overlay(alignment: .top) { content.fixedSize(horizontal: false, vertical: true) }
                .clipped()
        } else {
            ScrollView { content }
        }
    }
}
