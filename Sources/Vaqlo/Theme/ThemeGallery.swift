import AppKit
import SwiftUI

/// Витрина дизайн-системы — только в тестовой сборке: шрифты, цвета и базовые компоненты
/// в светлой и тёмной теме рядом. Примеры выдуманные, как в прототипе. Тексты не переводим:
/// экран для разработки.
struct ThemeGallery: View {
    var body: some View {
        ScrollView {
            HStack(alignment: .top, spacing: 0) {
                ThemeGalleryColumn(title: "Светлая").environment(\.colorScheme, .light)
                ThemeGalleryColumn(title: "Тёмная").environment(\.colorScheme, .dark)
            }
        }
        .frame(minWidth: 1100, minHeight: 640)
    }

    /// `sra4 Dev --render-theme-gallery <папка>`: снимки обеих тем в PNG — проверка без окна.
    @MainActor static func render(to folder: URL) throws {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        for (scheme, name) in [(ColorScheme.light, "light"), (.dark, "dark")] {
            let renderer = ImageRenderer(content: ThemeGalleryColumn(title: name)
                .environment(\.colorScheme, scheme)
                .frame(width: 640))
            renderer.scale = 2
            guard let image = renderer.cgImage,
                  let png = NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:]) else {
                throw VaqloError("ImageRenderer не нарисовал витрину (\(name))")
            }
            let url = folder.appendingPathComponent("theme-gallery-\(name).png")
            try png.write(to: url)
            print(url.path)
        }
    }
}

private struct ThemeGalleryColumn: View {
    let title: String
    @State private var segment = 0

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s20) {
            HStack(alignment: .firstTextBaseline) {
                Text("sra4").typeStyle(.logo).foregroundStyle(Palette.ink)
                Spacer()
                Text(title).typeStyle(.label).textCase(.uppercase).foregroundStyle(Palette.ink2)
            }

            section("Текст") { typeScale }
            section("Цвета") { swatches }
            section("Кнопки") { buttons }
            section("Метки") { chips }
            section("Аватары") { avatars }
            section("Панели") { panels }
            section("Сегменты и баннеры") { segmentsAndBanners }
        }
        .padding(Space.s24)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.bg2)
    }

    private func section<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: Space.s10) {
            LabelText(title)
            content()
        }
    }

    private var typeScale: some View {
        let samples: [(String, TypeStyle, String)] = [
            ("title-window", .titleWindow, "Ждут твоих действий"),
            ("title-drawer", .titleDrawer, "Q1 budget review"),
            ("title-panel", .titlePanel, "Главное"),
            ("reading", .reading, "I need your sign-off by Friday."),
            ("summary", .summary, "Просят утвердить бюджет поставщиков на Q1."),
            ("body", .body, "Ольга спрашивает, можно ли перенести созвон."),
            ("body-strong", .bodyStrong, "Julia Hartmann"),
            ("secondary", .secondary, "Почему: прямая просьба к тебе, срок — пятница."),
            ("small", .small, "Модель свободна"),
            ("caption", .caption, "Чат ничего не отправляет сам."),
            ("num", .num, "08:58 · 48:02 · 120 из 252"),
            ("num-strong", .numStrong, "13:00"),
        ]
        return VStack(alignment: .leading, spacing: Space.s6) {
            ForEach(samples.indices, id: \.self) { index in
                let (name, style, text) = samples[index]
                HStack(alignment: .firstTextBaseline, spacing: Space.s12) {
                    Text(name).typeStyle(.numSmall).foregroundStyle(Palette.ink3).frame(width: 84, alignment: .leading)
                    Text(text).typeStyle(style).foregroundStyle(Palette.ink)
                }
            }
        }
    }

    private var swatches: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: Space.s8), count: 6), spacing: Space.s8) {
            ForEach(Palette.all, id: \.name) { swatch in
                VStack(alignment: .leading, spacing: Space.s4) {
                    RoundedRectangle(cornerRadius: Radius.chip, style: .continuous)
                        .fill(swatch.color)
                        .overlay { RoundedRectangle(cornerRadius: Radius.chip, style: .continuous).strokeBorder(Palette.line) }
                        .frame(height: 28)
                    Text(swatch.name).typeStyle(.numSmall).foregroundStyle(Palette.ink2).lineLimit(1)
                }
            }
        }
    }

    private var buttons: some View {
        VStack(alignment: .leading, spacing: Space.s12) {
            HStack(spacing: Space.s6) {
                IconButton("Ответить", systemImage: "arrowshape.turn.up.left", kind: .primary) {}
                IconButton("Чат о письме", systemImage: "bubble.left", isOn: true) {}
                IconButton("Напомнить", systemImage: "bell") {}
                IconButton("Перевести", systemImage: "translate") {}
                IconButton("Сделано", systemImage: "checkmark") {}
                IconButton("В корзину", systemImage: "trash", kind: .danger) {}
                IconButton("Недоступно", systemImage: "archivebox") {}.disabled(true)
            }
            HStack(spacing: Space.s6) {
                IconButton("Открыть в календаре", systemImage: "arrow.up.forward.square", size: .small) {}
                IconButton("Закрыть", systemImage: "xmark", kind: .ghost, size: .small) {}
                IconButton("Все", systemImage: "chevron.right", kind: .ghost, size: .small) {}
                IconButton("Обработать: 2", systemImage: "sparkle", size: .small, badge: 2) {}
            }
            HStack(spacing: Space.s6) {
                Button("Отправить") {}.buttonStyle(LabelButtonStyle(.primary))
                Button("Отмена") {}.buttonStyle(LabelButtonStyle())
                Button { } label: { Label("Пересобрать", systemImage: "arrow.clockwise") }.buttonStyle(LabelButtonStyle(.ghost))
                Button("Удалить") {}.buttonStyle(LabelButtonStyle(.danger))
            }
        }
    }

    private var chipRow: some View {
        HStack(spacing: Space.s4) {
            Chip("лично тебе", kind: .vipMe)
            Chip("VIP", kind: .vip)
            Chip("важное", kind: .important)
            Chip("твоё действие", kind: .action)
            Chip("сегодня", kind: .due)
            Chip("3 дня", systemImage: "clock")
        }
    }

    private var chips: some View {
        VStack(alignment: .leading, spacing: Space.s8) {
            chipRow
            HStack(spacing: Space.s4) {
                Chip("сделано", kind: .done)
                Chip("следующая", kind: .accent)
                Chip("не обработано", kind: .warn)
                Chip("2", systemImage: "paperclip")
            }
            Panel(.inverse) { chipRow }
        }
    }

    private var avatars: some View {
        HStack(spacing: Space.s8) {
            Avatar(Avatar.initials(for: "Julia Hartmann"), size: .small)
            Avatar(Avatar.initials(for: "Julia Hartmann"))
            Avatar(Avatar.initials(for: "m.duval@example.com"), kind: .vip)
            Avatar(Avatar.initials(for: "Olga Petrenko"), kind: .vipMe)
            Avatar("Я", kind: .me)
            Avatar(Avatar.initials(for: "Julia Hartmann"), size: .large)
        }
    }

    private var panels: some View {
        HStack(alignment: .top, spacing: Space.s14) {
            Panel {
                PanelHeader("Главное", systemImage: "sparkle", meta: "09:00", metaIsNumeric: true) {
                    IconButton("Пересобрать", systemImage: "arrow.clockwise", kind: .ghost, size: .small) {}
                }
                Text("Два письма ждут ответа до пятницы, в 13:00 — созвон по бюджету.")
                    .typeStyle(.body)
            }
            Panel(.inverse) {
                PanelHeader("VIP · лично тебе", systemImage: "star.fill", meta: "1")
                HStack(spacing: Space.s8) {
                    Avatar("MD", kind: .vipMe)
                    VStack(alignment: .leading, spacing: 0) {
                        Text("Marc Duval").typeStyle(.bodyStrong)
                        Text("Контракт: нужна подпись").typeStyle(.secondary).foregroundStyle(Palette.invInk2)
                    }
                }
                HStack(spacing: Space.s4) {
                    Chip("твоё действие", kind: .action)
                    Chip("завтра", kind: .due)
                }
            }
        }
    }

    private var segmentsAndBanners: some View {
        VStack(alignment: .leading, spacing: Space.s8) {
            Segmented("Группы", selection: $segment, options: [
                .init(value: 0, label: "по темам"), .init(value: 1, label: "по сроку"), .init(value: 2, label: "без групп"),
            ])
            Banner(.info, systemImage: "sparkle", text: "Разбираю почту за 2 недели: 120 из 252.")
            Banner(.warn, systemImage: "waveform", text: "Идёт запись — разбор писем подождёт.") {
                Button("Запустить сейчас") {}.buttonStyle(LabelButtonStyle(height: 26))
            }
            Banner(.error, systemImage: "exclamationmark.triangle", text: "Вход в Google истёк.") {
                Button("Войти") {}.buttonStyle(LabelButtonStyle(.primary, height: 26))
            }
        }
    }
}
