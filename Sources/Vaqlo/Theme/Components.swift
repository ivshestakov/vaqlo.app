import SwiftUI

// Базовые компоненты дизайн-системы sra4. Описание видов и правил — в README компонентов
// дизайн-системы (IconButton, Button, Chip, Avatar, Card, Segmented, Banner).

// MARK: - Кнопка-иконка

/// Основная кнопка sra4: квадрат 32 или 28 с иконкой и подсказкой вместо подписи.
struct IconButton: View {
    let title: String
    let systemImage: String
    var kind: IconButtonStyle.Kind = .plain
    var size: IconButtonStyle.Size = .regular
    var isOn = false
    var badge: Int?
    let action: () -> Void

    /// `title` — подсказка и подпись для VoiceOver; с бейджем в ней же число («Обработать: 2»).
    init(_ title: String, systemImage: String, kind: IconButtonStyle.Kind = .plain,
         size: IconButtonStyle.Size = .regular, isOn: Bool = false, badge: Int? = nil,
         action: @escaping () -> Void) {
        self.title = title
        self.systemImage = systemImage
        self.kind = kind
        self.size = size
        self.isOn = isOn
        self.badge = badge
        self.action = action
    }

    var body: some View {
        Button(action: action) { Label(title, systemImage: systemImage) }
            .buttonStyle(IconButtonStyle(kind: kind, size: size, isOn: isOn, badge: badge))
            .help(title)
            .accessibilityAddTraits(isOn ? .isSelected : [])
    }
}

struct IconButtonStyle: ButtonStyle {
    enum Kind {
        /// `panel`, обводка `line`, тень.
        case plain
        /// Главное действие экрана — одно: `acc`.
        case primary
        /// Без фона и обводки, `ink2`: закрыть, «Все», навигация.
        case ghost
        /// Иконка `rust`: в корзину.
        case danger
    }

    enum Size {
        /// 32, с тенью; нажатие опускает на 1 pt.
        case regular
        /// 28, без тени: шапки карточек, дровер, строки.
        case small
    }

    var kind: Kind = .plain
    var size: Size = .regular
    /// Включённый переключатель: `acc-soft`, обводка и иконка `acc`.
    var isOn = false
    var badge: Int?

    func makeBody(configuration: Configuration) -> some View {
        IconButtonBody(configuration: configuration, style: self)
    }
}

private struct IconButtonBody: View {
    let configuration: ButtonStyleConfiguration
    let style: IconButtonStyle
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.underScrim) private var underScrim
    @Environment(\.onInverse) private var onInverse
    @State private var hovering = false

    private static let badgeStyle = TypeStyle(family: .mono, size: 10, lineHeight: 16, weight: 600, trackingEm: 0)

    var body: some View {
        let raised = style.size == .regular && style.kind != .ghost
        let pressed = raised && configuration.isPressed
        configuration.label
            .labelStyle(.iconOnly)
            .font(.system(size: 14, weight: .regular))
            .foregroundStyle(foreground)
            .frame(width: side, height: side)
            .surface(fill, border: border, radius: Radius.ctl,
                     shadow: raised ? (pressed ? Shadows.button.shifted(y: -1) : Shadows.button) : nil)
            .overlay(alignment: .topTrailing) {
                if let badge = style.badge {
                    Text("\(badge)")
                        .typeStyle(Self.badgeStyle)
                        .foregroundStyle(Palette.rustInk)
                        .padding(.horizontal, 4)
                        .frame(minWidth: 16, minHeight: 16)
                        .background(Palette.rust, in: RoundedRectangle(cornerRadius: 5, style: .continuous))
                        .offset(x: 5, y: -5)
                        .accessibilityHidden(true)  // число уже в подсказке
                }
            }
            .offset(y: pressed ? 1 : 0)
            .opacity(isEnabled || underScrim ? 1 : 0.5)  // под затемнением не бледнеем
            .contentShape(Rectangle())
            .onHover { hovering = $0 }
    }

    private var side: CGFloat { style.size == .regular ? Metrics.ctl : Metrics.ctlSm }
    /// Подсветка под курсором; у выключенной кнопки её нет, даже если курсор остался на ней.
    private var hot: Bool { hovering && isEnabled }

    private var fill: Color {
        if style.isOn && style.kind != .primary { return Palette.accSoft }
        switch style.kind {
        case .primary: return hot ? Palette.acc2 : Palette.acc
        case .ghost: return hot ? (onInverse ? Palette.invLine : Palette.hover) : .clear
        case .plain, .danger: return hot ? Palette.soft : Palette.panel
        }
    }

    private var border: Color {
        if style.isOn && style.kind != .primary { return Palette.acc }
        switch style.kind {
        case .primary: return fill
        case .ghost: return .clear
        case .plain, .danger: return Palette.line
        }
    }

    private var foreground: Color {
        if style.isOn && style.kind != .primary { return Palette.acc }
        switch style.kind {
        case .primary: return Palette.accInk
        case .ghost:
            if onInverse { return hot ? Palette.invInk : Palette.invInk2 }
            return hot ? Palette.ink : Palette.ink2
        case .danger: return Palette.rust
        case .plain: return Palette.ink
        }
    }
}

// MARK: - Кнопка с подписью

/// Кнопка с подписью — только решающие действия: в листах, баннерах и пустых состояниях.
struct LabelButtonStyle: ButtonStyle {
    enum Kind { case plain, primary, ghost, danger }

    var kind: Kind = .plain
    /// 28; в баннере — 26.
    var height: CGFloat = Metrics.ctlSm

    init(_ kind: Kind = .plain, height: CGFloat = Metrics.ctlSm) {
        self.kind = kind
        self.height = height
    }

    func makeBody(configuration: Configuration) -> some View {
        LabelButtonBody(configuration: configuration, style: self)
    }
}

private struct LabelButtonBody: View {
    let configuration: ButtonStyleConfiguration
    let style: LabelButtonStyle
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.underScrim) private var underScrim
    @State private var hovering = false

    private static let textStyle = TypeStyle(family: .sans, size: 12.5, lineHeight: 18, weight: 500, trackingEm: 0)

    var body: some View {
        configuration.label
            .labelStyle(CompactLabelStyle())
            .typeStyle(Self.textStyle)
            .lineLimit(1)
            .foregroundStyle(foreground)
            .padding(.horizontal, Space.s10)
            .frame(height: style.height)
            .surface(fill, border: border, radius: Radius.ctl)
            .opacity(isEnabled || underScrim ? 1 : 0.5)  // под затемнением не бледнеем
            .contentShape(Rectangle())
            .onHover { hovering = $0 }
    }

    private var hot: Bool { hovering && isEnabled }

    private var fill: Color {
        switch style.kind {
        case .primary: hot ? Palette.acc2 : Palette.acc
        case .ghost: hot ? Palette.hover : .clear
        case .plain, .danger: hot ? Palette.soft : Palette.panel
        }
    }

    private var border: Color {
        switch style.kind {
        case .primary: fill
        case .ghost: .clear
        case .plain, .danger: Palette.line
        }
    }

    private var foreground: Color {
        switch style.kind {
        case .primary: Palette.accInk
        case .danger: Palette.rust
        case .plain, .ghost: Palette.ink
        }
    }
}

/// Иконка 13 и подпись через 6 pt — как `.btn` в дизайн-системе.
private struct CompactLabelStyle: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: Space.s6) {
            configuration.icon.font(.system(size: 12))
            configuration.title
        }
    }
}

// MARK: - Метка

/// Метка — короткое состояние письма, встречи или записи: 20 pt, строчными, кроме имён.
struct Chip: View {
    enum Kind {
        case plain
        /// «Твоё действие».
        case action
        /// «Важное», с флажком.
        case important
        /// Срок «сегодня», «завтра», «просрочено».
        case due
        /// «Готово», «сделано».
        case done
        /// «Следующая», «напоминание», «транскрибируется».
        case accent
        /// «Не обработано».
        case warn
        /// «★ VIP».
        case vip
        /// «★ лично тебе».
        case vipMe
    }

    let text: String
    var kind: Kind = .plain
    var systemImage: String?
    @Environment(\.onInverse) private var onInverse

    init(_ text: String, kind: Kind = .plain, systemImage: String? = nil) {
        self.text = text
        self.kind = kind
        self.systemImage = systemImage
    }

    var body: some View {
        HStack(spacing: Space.s4) {
            if let symbol = systemImage ?? defaultSymbol {
                Image(systemName: symbol)
                    .font(.system(size: 9, weight: .semibold))
                    .foregroundStyle(iconColor)
            }
            Text(text).typeStyle(.chip).lineLimit(1)
        }
        .foregroundStyle(colors.ink)
        .padding(.horizontal, 7)
        .frame(height: Metrics.chip)
        .surface(colors.fill, border: colors.border, radius: Radius.chip)
        .fixedSize()
        .accessibilityElement(children: .combine)
    }

    private var defaultSymbol: String? {
        switch kind {
        case .important: "flag"
        case .vip, .vipMe: "star.fill"
        default: nil
        }
    }

    /// На `inv` метки прозрачные с обводкой `inv-line2`; срок и «лично тебе» остаются `rust`.
    private var colors: (fill: Color, ink: Color, border: Color) {
        if onInverse && kind != .due && kind != .vipMe { return (.clear, Palette.invInk, Palette.invLine2) }
        switch kind {
        case .plain: return (Palette.soft, Palette.ink, Palette.line)
        case .action: return (Palette.acc, Palette.accInk, Palette.acc)
        case .important: return (.clear, Palette.ink, Palette.ink2)
        case .done: return (Palette.accSoft, Palette.acc, .clear)
        case .accent: return (.clear, Palette.acc, Palette.acc)
        case .warn: return (Palette.warnBg, Palette.warnInk, .clear)
        case .vip: return (.clear, Palette.ink, Palette.star)
        case .due, .vipMe: return (Palette.rust, Palette.rustInk, Palette.rust)
        }
    }

    private var iconColor: Color {
        guard kind == .vip else { return colors.ink }
        return onInverse ? Palette.invStar : Palette.star
    }
}

// MARK: - Аватар

/// Аватар — квадрат со скруглением и инициалами. Фото не используем. Для VoiceOver
/// не виден: рядом всегда есть имя.
struct Avatar: View {
    enum Kind {
        case plain
        /// VIP — обводка 1,5 pt `star`.
        case vip
        /// VIP · лично тебе — `rust`.
        case vipMe
        /// Твои письма — «Я» на `acc`.
        case me
    }

    enum Size {
        /// 22 — плашка человека.
        case small
        /// 28 — строка списка.
        case regular
        /// 44 — дровер человека.
        case large

        var side: CGFloat { switch self { case .small: 22; case .regular: Metrics.avatar; case .large: 44 } }
        var radius: CGFloat { switch self { case .small: Radius.chip; case .regular: Radius.ctl; case .large: Radius.card } }
        /// Инициалы 600: 10, 11 и 15 pt.
        var textStyle: TypeStyle { switch self { case .small: Self.smallText; case .regular: Self.regularText; case .large: Self.largeText } }

        private static let smallText = TypeStyle(family: .sans, size: 10, lineHeight: 10, weight: 600, trackingEm: 0)
        private static let regularText = TypeStyle(family: .sans, size: 11, lineHeight: 11, weight: 600, trackingEm: 0)
        private static let largeText = TypeStyle(family: .sans, size: 15, lineHeight: 15, weight: 600, trackingEm: 0)
    }

    let initials: String
    var kind: Kind = .plain
    var size: Size = .regular
    @Environment(\.onInverse) private var onInverse

    init(_ initials: String, kind: Kind = .plain, size: Size = .regular) {
        self.initials = initials
        self.kind = kind
        self.size = size
    }

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: size.radius, style: .continuous)
        Text(initials)
            .typeStyle(size.textStyle)
            .foregroundStyle(colors.ink)
            .frame(width: size.side, height: size.side)
            .background(colors.fill, in: shape)
            .overlay {
                if kind == .vip {
                    shape.strokeBorder(onInverse ? Palette.invStar : Palette.star, lineWidth: 1.5)
                }
            }
            .accessibilityHidden(true)
    }

    private var colors: (fill: Color, ink: Color) {
        switch kind {
        case .vipMe: (Palette.rust, Palette.rustInk)
        case .me: (Palette.acc, Palette.accInk)
        case .plain, .vip: onInverse ? (Palette.invLine, Palette.invInk) : (Palette.soft, Palette.ink)
        }
    }

    /// Инициалы из имени или адреса: «Julia Hartmann» → «JH», «j.hartmann@…» → «JH».
    static func initials(for name: String) -> String {
        let base = name.contains("@") ? String(name.prefix { $0 != "@" }) : name
        let letters = base.split { !$0.isLetter && !$0.isNumber }.prefix(2).compactMap(\.first)
        return letters.isEmpty ? "?" : String(letters).uppercased()
    }
}

// MARK: - Панель

/// Карточка или панель: `panel`, обводка `line`, радиус `r-panel`, тень. Инверсная — VIP · лично тебе.
struct Panel<Content: View>: View {
    enum Style { case plain, inverse }

    var style: Style = .plain
    var spacing: CGFloat = Space.s8
    @ViewBuilder let content: Content

    init(_ style: Style = .plain, spacing: CGFloat = Space.s8, @ViewBuilder content: () -> Content) {
        self.style = style
        self.spacing = spacing
        self.content = content()
    }

    /// У инверсной первый слой тени темнее обычного: `hard` на светлом `inv` не виден.
    private static var inverseShadow: ShadowStyle {
        ShadowStyle([ShadowLayer(x: 0, y: 2, blur: 0, spread: 0, color: .black.opacity(0.25))]
                    + Shadows.panel.layers.dropFirst())
    }

    var body: some View {
        let inverse = style == .inverse
        VStack(alignment: .leading, spacing: spacing) { content }
            .padding(.vertical, Space.s12)
            .padding(.horizontal, Space.s14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .foregroundStyle(inverse ? Palette.invInk : Palette.ink)
            .surface(inverse ? Palette.inv : Palette.panel, border: inverse ? Palette.inv : Palette.line,
                     radius: Radius.panel, shadow: inverse ? Self.inverseShadow : Shadows.panel)
            .environment(\.onInverse, inverse)
    }
}

/// Шапка карточки: иконка `acc`, заголовок, справа подпись и кнопка.
struct PanelHeader<Accessory: View>: View {
    let title: String
    var systemImage: String?
    var meta: String?
    /// Подпись — время или счётчик: моноширинным.
    var metaIsNumeric = false
    @ViewBuilder let accessory: Accessory
    @Environment(\.onInverse) private var onInverse

    init(_ title: String, systemImage: String? = nil, meta: String? = nil, metaIsNumeric: Bool = false,
         @ViewBuilder accessory: () -> Accessory) {
        self.title = title
        self.systemImage = systemImage
        self.meta = meta
        self.metaIsNumeric = metaIsNumeric
        self.accessory = accessory()
    }

    var body: some View {
        HStack(spacing: Space.s8) {
            if let systemImage {
                Image(systemName: systemImage)
                    .font(.system(size: 13))
                    .foregroundStyle(onInverse ? Palette.invStar : Palette.acc)
            }
            Text(title).typeStyle(.titlePanel).accessibilityAddTraits(.isHeader)
            Spacer(minLength: Space.s8)
            if let meta {
                Text(meta)
                    .typeStyle(metaIsNumeric ? .num : .small)
                    .foregroundStyle(onInverse ? Palette.invInk2 : Palette.ink2)
            }
            accessory.padding(.vertical, -4).padding(.trailing, -6)
        }
        .frame(minHeight: 22)
    }
}

extension PanelHeader where Accessory == EmptyView {
    init(_ title: String, systemImage: String? = nil, meta: String? = nil, metaIsNumeric: Bool = false) {
        self.init(title, systemImage: systemImage, meta: meta, metaIsNumeric: metaIsNumeric) { EmptyView() }
    }
}

// MARK: - Сегменты

/// Переключатель из 2–4 вариантов: выбранный — `acc`. Для VoiceOver — обычный выбор из списка.
struct Segmented<Value: Hashable>: View {
    struct Option {
        let value: Value
        let label: String
    }

    let title: String
    @Binding var selection: Value
    let options: [Option]

    init(_ title: String, selection: Binding<Value>, options: [Option]) {
        self.title = title
        self._selection = selection
        self.options = options
    }

    var body: some View {
        HStack(spacing: 0) {
            ForEach(options.indices, id: \.self) { index in
                let option = options[index]
                SegmentButton(label: option.label, isSelected: option.value == selection) {
                    selection = option.value
                }
            }
        }
        .padding(Space.s2)
        .surface(Palette.soft, border: Palette.line, radius: 7)
        .fixedSize()
        .accessibilityRepresentation {
            Picker(title, selection: $selection) {
                ForEach(options.indices, id: \.self) { Text(options[$0].label).tag(options[$0].value) }
            }
        }
    }
}

private struct SegmentButton: View {
    let label: String
    let isSelected: Bool
    let action: () -> Void
    @State private var hovering = false

    private static let regular = TypeStyle(family: .sans, size: 12, lineHeight: 22, weight: 400, trackingEm: 0)
    private static let selected = TypeStyle(family: .sans, size: 12, lineHeight: 22, weight: 600, trackingEm: 0)

    var body: some View {
        Button(action: action) {
            Text(label)
                .typeStyle(isSelected ? Self.selected : Self.regular)
                .foregroundStyle(isSelected ? Palette.accInk : Palette.ink)
                .padding(.horizontal, 9)
                .frame(height: 22)
                .background(isSelected ? Palette.acc : hovering ? Palette.hover : .clear,
                            in: RoundedRectangle(cornerRadius: 5, style: .continuous))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { hovering = $0 }
    }
}

// MARK: - Баннер

/// Баннер состояния над списком: идёт запись, разбор бэклога, вход истёк, нет сети.
struct Banner<Actions: View>: View {
    enum Kind {
        /// Справка и ход работы: `acc-soft`.
        case info
        /// Ждёт или ограничено: `warn-bg`.
        case warn
        /// Не работает: `err-bg`.
        case error
    }

    let kind: Kind
    let systemImage: String
    let text: String
    @ViewBuilder let actions: Actions

    init(_ kind: Kind, systemImage: String, text: String, @ViewBuilder actions: () -> Actions) {
        self.kind = kind
        self.systemImage = systemImage
        self.text = text
        self.actions = actions()
    }

    var body: some View {
        HStack(spacing: Space.s10) {
            Image(systemName: systemImage).font(.system(size: 13))
            Text(text)
                .typeStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .fixedSize(horizontal: false, vertical: true)
            actions
        }
        .foregroundStyle(colors.ink)
        .padding(.vertical, Space.s6)
        .padding(.leading, Space.s12)
        .padding(.trailing, Space.s10)
        .frame(minHeight: 36)
        .surface(colors.fill, radius: Radius.ctl)
        .accessibilityElement(children: .contain)
    }

    private var colors: (fill: Color, ink: Color) {
        switch kind {
        case .info: (Palette.accSoft, Palette.acc)
        case .warn: (Palette.warnBg, Palette.warnInk)
        case .error: (Palette.errBg, Palette.errInk)
        }
    }
}

extension Banner where Actions == EmptyView {
    init(_ kind: Kind, systemImage: String, text: String) {
        self.init(kind, systemImage: systemImage, text: text) { EmptyView() }
    }
}

// MARK: - Заголовок группы

/// Заголовок группы или раздела: ЗАГЛАВНЫМИ, `ink2`, иконка `acc`, справа — обычным текстом.
struct LabelText: View {
    let text: String
    var systemImage: String?
    var meta: String?
    @Environment(\.onInverse) private var onInverse

    private static let metaStyle = TypeStyle(family: .sans, size: 11, lineHeight: 16, weight: 400, trackingEm: 0)

    init(_ text: String, systemImage: String? = nil, meta: String? = nil) {
        self.text = text
        self.systemImage = systemImage
        self.meta = meta
    }

    var body: some View {
        HStack(spacing: Space.s6) {
            if let systemImage {
                Image(systemName: systemImage)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(onInverse ? Palette.invStar : Palette.acc)
            }
            Text(text).textCase(.uppercase).typeStyle(.label)
            if let meta {
                Text(meta).typeStyle(Self.metaStyle)
            }
        }
        .foregroundStyle(onInverse ? Palette.invInk2 : Palette.ink2)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }
}
