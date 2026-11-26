// Сгенерировано scripts/gen_theme.py из Resources/Theme/tokens.json — руками не править.
// Дизайн-система sra4, версия токенов 1. Правка: tokens.json из дизайн-системы → Resources/Theme → scripts/gen_theme.py.

import SwiftUI

/// Цвета: у каждого токена светлое и тёмное значение, macOS выбирает по оформлению окна.
enum Palette {
    /// Фон экрана, центр радиального градиента bg1 → bg2 → bg3. На нём лежат панели.
    static let bg1 = Color.token("bg1", light: RGBA(0xF2F0DC), dark: RGBA(0x2A2E1F))
    /// Фон экрана, середина градиента. Заголовок раздела (ink) и подпись (ink2) стоят прямо на нём.
    static let bg2 = Color.token("bg2", light: RGBA(0xE7E4C9), dark: RGBA(0x21251A))
    /// Фон экрана, края градиента.
    static let bg3 = Color.token("bg3", light: RGBA(0xDCD9BB), dark: RGBA(0x191B12))
    /// Мягкая виньетка по краям окна: inset-тень 50px. Строк развёртки нет.
    static let vignette = Color.token("vignette", light: RGBA(0x282814, alpha: 0.22), dark: RGBA(0x000000, alpha: 0.35))
    // case — нет в приложении: рабочий стол вокруг окна от macOS.
    /// Подложка боковой панели поверх фона экрана.
    static let side = Color.token("side", light: RGBA(0xFFFFF0, alpha: 0.4), dark: RGBA(0x000000, alpha: 0.18))
    // menubar — нет в приложении: строка меню и уведомления от macOS.
    /// Карточки и панели: блоки «Сегодня», список писем, чат, разбор, кнопки.
    static let panel = Color.token("panel", light: RGBA(0xF6F4E3), dark: RGBA(0x2C3121))
    /// Поверхность для чтения: письмо, дровер, листы, ответ модели в чате.
    static let paper = Color.token("paper", light: RGBA(0xFBFAF0), dark: RGBA(0x262A1C))
    /// Тихая заливка: метки, дорожка шкалы дня, аватары, сегменты.
    static let soft = Color.token("soft", light: RGBA(0xEBE8D0), dark: RGBA(0x363B29))
    /// Поля ввода: поиск, чат, черновик.
    static let field = Color.token("field", light: RGBA(0xFBFAF0), dark: RGBA(0x222619))
    /// Подсветка строки или кнопки под курсором.
    static let hover = Color.token("hover", light: RGBA(0x1F2216, alpha: 0.06), dark: RGBA(0xECEACF, alpha: 0.07))
    /// Обводки панелей, кнопок и меток, разделитель шапки письма.
    static let line = Color.token("line", light: RGBA(0xC3BF9C), dark: RGBA(0x4A5036))
    /// Разделители строк внутри панели.
    static let lineSoft = Color.token("line-soft", light: RGBA(0xDCD8BB), dark: RGBA(0x3A3F2B))
    /// Основной текст на panel, paper, soft, acc-soft, rust-soft и фоне экрана.
    static let ink = Color.token("ink", light: RGBA(0x1F2216), dark: RGBA(0xECEACF))
    /// Второстепенный текст: сводки, подписи, время, заголовки групп. На panel, paper, soft, side, acc-soft, rust-soft и фоне экрана.
    static let ink2 = Color.token("ink2", light: RGBA(0x474D30), dark: RGBA(0xC5C3A2))
    /// Третий уровень: «скоро» в боковой панели, плейсхолдеры, контур прошедшей встречи на шкале. На panel, side, field.
    static let ink3 = Color.token("ink3", light: RGBA(0x5A6041), dark: RGBA(0xAEAC8B))
    /// Оливковый акцент: активный раздел, главная кнопка, иконки, ссылки. Как текст — на panel, paper, acc-soft.
    static let acc = Color.token("acc", light: RGBA(0x4E5D22), dark: RGBA(0xB3C463))
    /// Текст и иконки на acc и acc2.
    static let accInk = Color.token("acc-ink", light: RGBA(0xF6F4E3), dark: RGBA(0x1A1D12))
    /// Второй оливковый: блоки шкалы дня, волна записи, наведение на главной кнопке, кольца.
    static let acc2 = Color.token("acc2", light: RGBA(0x66752C), dark: RGBA(0x8FA04A))
    /// Включённая кнопка, «готово», инфо-баннер, выбранный связанный элемент. Текст на нём — acc или ink.
    static let accSoft = Color.token("acc-soft", light: RGBA(0xE2E5C3), dark: RGBA(0x3A4224))
    /// Подпись времени внутри блока шкалы дня, на acc и acc2.
    static let blkInk = Color.token("blk-ink", light: RGBA(0xF6F4E3), dark: RGBA(0x1A1D12))
    /// Точка «работает» в подвале боковой панели.
    static let led = Color.token("led", light: RGBA(0x6F8A2A), dark: RGBA(0xA9C44A))
    /// Киноварь — единственный сигнальный цвет: VIP · лично тебе, срок «сегодня», идёт запись, счётчик VIP. Только заливкой, текст на ней — rust-ink.
    static let rust = Color.token("rust", light: RGBA(0xA63D17), dark: RGBA(0xB84A1F))
    /// Текст и иконки на rust.
    static let rustInk = Color.token("rust-ink", light: RGBA(0xFFFFFF), dark: RGBA(0xFFFFFF))
    /// Заливка строки «VIP · лично тебе» в списке писем. Текст на ней — ink и ink2.
    static let rustSoft = Color.token("rust-soft", light: RGBA(0xF4E0D3), dark: RGBA(0x44281C))
    /// Звезда VIP, метка «сейчас» на шкалах, обводка VIP-аватара. На panel, paper, side. Как текст — заголовок VIP в меню.
    static let star = Color.token("star", light: RGBA(0xA63D17), dark: RGBA(0xF08A5D))
    /// Точка кнопки записи.
    static let rec = Color.token("rec", light: RGBA(0xC94A1E), dark: RGBA(0xFF6A3D))
    /// Инверсия: блок «VIP · лично тебе» на «Сегодня», полоса VIP в письме, выбранная строка списка.
    static let inv = Color.token("inv", light: RGBA(0x2A2E1D), dark: RGBA(0xE9E6CC))
    /// Основной текст на inv.
    static let invInk = Color.token("inv-ink", light: RGBA(0xF1EFDC), dark: RGBA(0x1F2216))
    /// Второстепенный текст на inv.
    static let invInk2 = Color.token("inv-ink2", light: RGBA(0xD2CFAE), dark: RGBA(0x474D30))
    /// Звезда и обводка VIP-аватара на inv.
    static let invStar = Color.token("inv-star", light: RGBA(0xF08A5D), dark: RGBA(0xA63D17))
    /// Разделители строк внутри inv, фон аватара в выбранной строке.
    static let invLine = Color.token("inv-line", light: RGBA(0xF1EFDC, alpha: 0.16), dark: RGBA(0x1F2216, alpha: 0.16))
    /// Обводка меток внутри inv.
    static let invLine2 = Color.token("inv-line2", light: RGBA(0xF1EFDC, alpha: 0.4), dark: RGBA(0x1F2216, alpha: 0.4))
    /// Точка и кольцо «ждёт»: нет сети, модель ждёт конца записи. Только графика, не текст.
    static let amber = Color.token("amber", light: RGBA(0x8F6500), dark: RGBA(0xE0B040))
    /// Предупреждение: идёт запись, нет сети, запись не обработана, найденное слово. Текст — warn-ink.
    static let warnBg = Color.token("warn-bg", light: RGBA(0xF0E3B4), dark: RGBA(0x3D3418))
    /// Текст на warn-bg.
    static let warnInk = Color.token("warn-ink", light: RGBA(0x523D00), dark: RGBA(0xF0D58A))
    /// Ошибка: вход истёк, подтверждение удаления. Текст — err-ink.
    static let errBg = Color.token("err-bg", light: RGBA(0xF3DCCF), dark: RGBA(0x45231A))
    /// Текст на err-bg.
    static let errInk = Color.token("err-ink", light: RGBA(0x8A2C0C), dark: RGBA(0xFFB291))
    /// Первый спикер в транскрипте, на paper.
    static let sp0 = Color.token("sp0", light: RGBA(0x4E5D22), dark: RGBA(0xB3C463))
    /// Второй спикер в транскрипте, на paper.
    static let sp1 = Color.token("sp1", light: RGBA(0xA63D17), dark: RGBA(0xF08A5D))
    /// Третий спикер в транскрипте, на paper.
    static let sp2 = Color.token("sp2", light: RGBA(0x2C5870), dark: RGBA(0x8FC3DC))
    /// Четвёртый спикер в транскрипте, на paper.
    static let sp3 = Color.token("sp3", light: RGBA(0x7A3C62), dark: RGBA(0xE39AC6))
    /// Пятый спикер в транскрипте, на paper.
    static let sp4 = Color.token("sp4", light: RGBA(0x6E5200), dark: RGBA(0xE0BF5C))
    /// Цвет жёсткой тени 2px под кнопками и панелями.
    static let hard = Color.token("hard", light: RGBA(0xCDC9A8), dark: RGBA(0x0F110A))
    /// Цвет мягкой тени панелей.
    static let shadow = Color.token("shadow", light: RGBA(0x3C3C1E, alpha: 0.1), dark: RGBA(0x000000, alpha: 0.35))
    /// Затемнение под дровером и листом, всегда вместе с размытием 3px.
    static let scrim = Color.token("scrim", light: RGBA(0x1E2012, alpha: 0.22), dark: RGBA(0x000000, alpha: 0.38))

    /// Все цвета по порядку дизайн-системы — для витрины.
    static let all: [(name: String, color: Color)] = [
        ("bg1", bg1),
        ("bg2", bg2),
        ("bg3", bg3),
        ("vignette", vignette),
        ("side", side),
        ("panel", panel),
        ("paper", paper),
        ("soft", soft),
        ("field", field),
        ("hover", hover),
        ("line", line),
        ("line-soft", lineSoft),
        ("ink", ink),
        ("ink2", ink2),
        ("ink3", ink3),
        ("acc", acc),
        ("acc-ink", accInk),
        ("acc2", acc2),
        ("acc-soft", accSoft),
        ("blk-ink", blkInk),
        ("led", led),
        ("rust", rust),
        ("rust-ink", rustInk),
        ("rust-soft", rustSoft),
        ("star", star),
        ("rec", rec),
        ("inv", inv),
        ("inv-ink", invInk),
        ("inv-ink2", invInk2),
        ("inv-star", invStar),
        ("inv-line", invLine),
        ("inv-line2", invLine2),
        ("amber", amber),
        ("warn-bg", warnBg),
        ("warn-ink", warnInk),
        ("err-bg", errBg),
        ("err-ink", errInk),
        ("sp0", sp0),
        ("sp1", sp1),
        ("sp2", sp2),
        ("sp3", sp3),
        ("sp4", sp4),
        ("hard", hard),
        ("shadow", shadow),
        ("scrim", scrim),
    ]
}

/// Отступы, pt.
enum Space {
    /// Между строками списка; отступ внутри сегмента.
    static let s2: CGFloat = 2
    /// Между метками; между строкой и подписью.
    static let s4: CGFloat = 4
    /// Между кнопками-иконками в панели инструментов.
    static let s6: CGFloat = 6
    /// Внутренний отступ строки; между пунктами меню; отступ полей ввода.
    static let s8: CGFloat = 8
    /// Между иконкой и подписью; между аватаром и текстом.
    static let s10: CGFloat = 10
    /// Между панелями контента; отступ карточки по вертикали.
    static let s12: CGFloat = 12
    /// Между карточками «Сегодня»; внутренний отступ карточки по горизонтали.
    static let s14: CGFloat = 14
    /// Поля контента от краёв окна; отступ дровера.
    static let s16: CGFloat = 16
    /// Левое поле панели инструментов и «Сегодня».
    static let s20: CGFloat = 20
    /// Нижнее поле прокручиваемых страниц.
    static let s24: CGFloat = 24
}

/// Радиусы скругления, pt.
enum Radius {
    /// Метки, блоки шкалы, точки сегмента.
    static let chip: CGFloat = 6
    /// Кнопки, пункты боковой панели, строки списка, поля, аватары.
    static let ctl: CGFloat = 8
    /// Вложенные блоки: разбор, плеер, карточка аккаунта, меню.
    static let card: CGFloat = 10
    /// Панели и карточки на фоне экрана, черновик.
    static let panel: CGFloat = 12
    /// Листы, уведомление, окно в макетах.
    static let sheet: CGFloat = 14
}

/// Размеры каркаса и элементов, pt.
enum Metrics {
    /// Ширина боковой панели.
    static let sidebar: CGFloat = 216
    /// Высота панели инструментов.
    static let toolbar: CGFloat = 60
    /// Ширина списка писем и шкалы календаря.
    static let list: CGFloat = 300
    /// Ширина чата о письме.
    static let chat: CGFloat = 300
    /// Ширина дровера.
    static let drawer: CGFloat = 400
    /// Кнопка-иконка, пункт боковой панели, поиск.
    static let ctl: CGFloat = 32
    /// Малая кнопка-иконка в шапках панелей, кнопка с подписью.
    static let ctlSm: CGFloat = 28
    /// Высота метки.
    static let chip: CGFloat = 20
    /// Минимальная строка в карточке «Сегодня».
    static let row: CGFloat = 44
    /// Иконка в кнопке и строке; 13px внутри текста, 11px в метке.
    static let icon: CGFloat = 16
    /// Аватар в строке; 22px в плашке человека, 44px в дровере.
    static let avatar: CGFloat = 28
}

/// Тени. Геометрия у тем общая, цвет у каждого слоя свой для светлой и тёмной.
enum Shadows {
    /// Под кнопкой-иконкой 32 и кнопкой записи. Нажатие — 1px.
    static let button = ShadowStyle([
        ShadowLayer(x: 0, y: 2, blur: 0, spread: 0, color: .token("button-shadow.0", light: RGBA(0xCDC9A8), dark: RGBA(0x0F110A))),
    ])
    /// Панели и карточки на фоне экрана.
    static let panel = ShadowStyle([
        ShadowLayer(x: 0, y: 2, blur: 0, spread: 0, color: .token("panel-shadow.0", light: RGBA(0xCDC9A8), dark: RGBA(0x0F110A))),
        ShadowLayer(x: 0, y: 10, blur: 20, spread: 0, color: .token("panel-shadow.1", light: RGBA(0x3C3C1E, alpha: 0.1), dark: RGBA(0x000000, alpha: 0.35))),
    ])
    /// Меню, поповер напоминания, лист, уведомление.
    static let pop = ShadowStyle([
        ShadowLayer(x: 0, y: 12, blur: 32, spread: 0, color: .token("pop-shadow.0", light: RGBA(0x1E2012, alpha: 0.22), dark: RGBA(0x000000, alpha: 0.55))),
        ShadowLayer(x: 0, y: 0, blur: 0, spread: 0.5, color: .token("pop-shadow.1", light: RGBA(0x1E2012, alpha: 0.25), dark: RGBA(0xECEACF, alpha: 0.18))),
    ])
    /// Левый край дровера над затемнением.
    static let drawer = ShadowStyle([
        ShadowLayer(x: -18, y: 0, blur: 40, spread: 0, color: .token("drawer-shadow.0", light: RGBA(0x14160A, alpha: 0.3), dark: RGBA(0x000000, alpha: 0.5))),
    ])
    // win-shadow — нет в приложении: тень окна от macOS.
}

/// Семейства шрифтов; значение — начало PostScript-имени начертания (`IBMPlexSans-SemiBold`).
enum FontFamily: String {
    /// "IBM Plex Sans", -apple-system, BlinkMacSystemFont, "Helvetica Neue", Arial, sans-serif
    case sans = "IBMPlexSans"
    /// "IBM Plex Mono", ui-monospace, "SF Mono", Menlo, monospace
    case mono = "IBMPlexMono"
    /// "Pixelify Sans", "IBM Plex Mono", ui-monospace, monospace
    case pixel = "PixelifySans"
}

extension TypeStyle {
    // Логотип
    /// Только слово sra4 в боковой панели и на обложках. Больше нигде.
    static let logo = TypeStyle(family: .pixel, size: 24, lineHeight: 32, weight: 600, trackingEm: 0.04)
    // Заголовки
    /// Заголовок раздела в панели инструментов.
    static let titleWindow = TypeStyle(family: .sans, size: 20, lineHeight: 28, weight: 600, trackingEm: 0)
    /// Тема письма, название встречи или записи в колонке деталей.
    static let titleLetter = TypeStyle(family: .sans, size: 20, lineHeight: 26, weight: 600, trackingEm: 0)
    /// Заголовок в дровере.
    static let titleDrawer = TypeStyle(family: .sans, size: 18, lineHeight: 24, weight: 600, trackingEm: 0)
    /// Заголовок листа.
    static let titleSheet = TypeStyle(family: .sans, size: 16, lineHeight: 22, weight: 600, trackingEm: 0)
    /// Заголовок карточки и панели, рядом иконка acc.
    static let titlePanel = TypeStyle(family: .sans, size: 13, lineHeight: 22, weight: 600, trackingEm: 0)
    // Текст
    /// Текст письма и черновика, «Главное». Ширина — до 64 знаков.
    static let reading = TypeStyle(family: .sans, size: 14, lineHeight: 23, weight: 400, trackingEm: 0)
    /// Сводка в разборе письма.
    static let summary = TypeStyle(family: .sans, size: 13.5, lineHeight: 21, weight: 400, trackingEm: 0)
    /// Основной текст интерфейса.
    static let body = TypeStyle(family: .sans, size: 13, lineHeight: 20, weight: 400, trackingEm: 0)
    /// Отправитель в строке, пункт активного раздела.
    static let bodyStrong = TypeStyle(family: .sans, size: 13, lineHeight: 20, weight: 600, trackingEm: 0)
    /// Сводка в строке, причина разбора, шапка письма.
    static let secondary = TypeStyle(family: .sans, size: 12.5, lineHeight: 19, weight: 400, trackingEm: 0)
    /// Подвал боковой панели, подпись к полю.
    static let small = TypeStyle(family: .sans, size: 12, lineHeight: 18, weight: 400, trackingEm: 0)
    /// Подписи под настройками, примечание в чате.
    static let caption = TypeStyle(family: .sans, size: 11.5, lineHeight: 16, weight: 400, trackingEm: 0)
    // Метки
    /// Заголовок группы и раздела: ЗАГЛАВНЫМИ, ink2.
    static let label = TypeStyle(family: .sans, size: 11, lineHeight: 16, weight: 600, trackingEm: 0.08)
    /// Текст метки: строчными, кроме имён.
    static let chip = TypeStyle(family: .sans, size: 11, lineHeight: 20, weight: 600, trackingEm: 0)
    // Числа
    /// Время, счётчики, размеры файлов, деления шкалы. Только цифры и единицы.
    static let num = TypeStyle(family: .mono, size: 12, lineHeight: 18, weight: 400, trackingEm: 0)
    /// Время начала встречи, таймер записи.
    static let numStrong = TypeStyle(family: .mono, size: 12.5, lineHeight: 18, weight: 600, trackingEm: 0)
    /// Деления шкалы дня, бейдж на кнопке.
    static let numSmall = TypeStyle(family: .mono, size: 11, lineHeight: 16, weight: 400, trackingEm: 0)
}
