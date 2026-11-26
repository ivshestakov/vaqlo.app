import SwiftUI

/// Строка состояния в подвале боковой панели: точка и текст.
struct StatusLine: Equatable {
    enum Tone { case idle, ok, busy, wait, error }

    var tone: Tone
    var text: String
    /// Точка мигает: идёт работа.
    var pulse = false
}

/// Всё, что боковая панель показывает, кроме выбора: собирается из сервисов в `MainView`
/// или из выдуманных данных для снимков.
struct SidebarStatus {
    /// Счётчики на пунктах; нет ключа — счётчика нет.
    var badges: [ShellSection: Int] = [:]
    var modelLine: StatusLine
    var accountName: String
    var accountDetail: String?
}

/// Боковая панель: логотип, разделы, подвал с моделью и аккаунтом. Видна всегда.
struct Sidebar: View {
    let status: SidebarStatus
    let selection: ShellSection
    let onSelect: (ShellSection) -> Void
    let onSettings: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Кнопки окна рисует macOS — над этим местом.
            Color.clear.frame(height: 28)
            Text("sra4")
                .typeStyle(.logo)
                .foregroundStyle(Palette.ink)
                .padding(.horizontal, Space.s8)
                .frame(height: 32)
                .padding(.bottom, Space.s10)
                .accessibilityAddTraits(.isHeader)

            LiveScrollView {
                VStack(alignment: .leading, spacing: 2) {
                    item(.today, title: L("side.today"), systemImage: "sun.max")
                    header(L("side.meetings"))
                    item(.recordings, title: L("nav.recordings"), systemImage: "waveform")
                }
                .padding(.horizontal, 4)
            }
            .scrollIndicators(.never)
            .padding(.horizontal, -4)
            .accessibilityElement(children: .contain)
            .accessibilityLabel(L("side.nav"))

            footer
        }
        .padding(Space.s12)
    }

    private func item(_ section: ShellSection, title: String, systemImage: String) -> some View {
        let isOn = selection == section
        return Button { onSelect(section) } label: {
            HStack(spacing: Space.s10) {
                Image(systemName: systemImage)
                    .font(.system(size: 14))
                    .foregroundStyle(isOn ? Palette.accInk : Palette.acc)
                    .frame(width: Metrics.icon)
                Text(title).typeStyle(isOn ? .bodyStrong : .body).lineLimit(1)
                Spacer(minLength: Space.s4)
                if let count = status.badges[section] {
                    Text("\(count)")
                        .typeStyle(.num)
                        .foregroundStyle(isOn ? Palette.accInk : Palette.ink2)
                }
            }
            .foregroundStyle(isOn ? Palette.accInk : Palette.ink)
        }
        .buttonStyle(SidebarItemStyle(isOn: isOn))
        .accessibilityAddTraits(isOn ? .isSelected : [])
        .accessibilityValue(status.badges[section].map(String.init) ?? "")
    }

    private func header(_ title: String) -> some View {
        Text(title)
            .textCase(.uppercase)
            .typeStyle(.label)
            .foregroundStyle(Palette.ink2)
            .padding(.horizontal, Space.s10)
            .padding(.bottom, Space.s4)
            .frame(maxWidth: .infinity, minHeight: 28, alignment: .bottomLeading)
            .accessibilityAddTraits(.isHeader)
    }

    private var footer: some View {
        VStack(alignment: .leading, spacing: Space.s6) {
            statusRow(status.modelLine)
            HStack(spacing: Space.s10) {
                Avatar(Avatar.initials(for: status.accountName), kind: .me)
                VStack(alignment: .leading, spacing: 0) {
                    Text(status.accountName).typeStyle(Self.accountName).foregroundStyle(Palette.ink)
                    if let detail = status.accountDetail {
                        Text(detail).typeStyle(.caption).foregroundStyle(Palette.ink2)
                    }
                }
                .lineLimit(1)
                .frame(maxWidth: .infinity, alignment: .leading)
                IconButton(L("side.settings"), systemImage: "gearshape", kind: .ghost, size: .small, action: onSettings)
            }
            .padding(.vertical, Space.s6)
            .padding(.leading, Space.s8)
            .padding(.trailing, Space.s6)
            .background(Palette.panel, in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
            .overlay { RoundedRectangle(cornerRadius: Radius.card, style: .continuous).strokeBorder(Palette.line) }
            .padding(.top, 2)
        }
        .padding(.top, Space.s10)
        .overlay(alignment: .top) { Palette.line.frame(height: 1) }
        .padding(.top, Space.s8)
    }

    private static let accountName = TypeStyle(family: .sans, size: 12.5, lineHeight: 16, weight: 600, trackingEm: 0)

    private func statusRow(_ line: StatusLine) -> some View {
        HStack(spacing: Space.s8) {
            StatusDot(tone: line.tone, pulse: line.pulse)
            Text(line.text).typeStyle(.small).foregroundStyle(Palette.ink2).lineLimit(1).truncationMode(.tail)
        }
        .padding(.horizontal, Space.s10)
        .accessibilityElement(children: .combine)
    }
}

/// Точка состояния 8 pt: серая — нет, зелёная — в порядке, `acc` — работает, янтарная — ждёт, `rust` — ошибка.
struct StatusDot: View {
    let tone: StatusLine.Tone
    var pulse = false
    @State private var dimmed = false

    var body: some View {
        Circle()
            .fill(color)
            .frame(width: 8, height: 8)
            .opacity(pulse && dimmed ? 0.35 : 1)
            .onAppear(perform: animate)
            .onChange(of: pulse) { animate() }
            .accessibilityHidden(true)
    }

    private func animate() {
        guard pulse else { dimmed = false; return }
        withAnimation(.easeInOut(duration: 0.6).repeatForever(autoreverses: true)) { dimmed = true }
    }

    private var color: Color {
        switch tone {
        case .idle: Palette.ink3
        case .ok: Palette.led
        case .busy: Palette.acc
        case .wait: Palette.amber
        case .error: Palette.rust
        }
    }
}

/// Пункт боковой панели: 32 pt, под курсором `hover`, выбранный — `acc`.
private struct SidebarItemStyle: ButtonStyle {
    let isOn: Bool

    func makeBody(configuration: Configuration) -> some View {
        SidebarItemBody(configuration: configuration, isOn: isOn)
    }
}

private struct SidebarItemBody: View {
    let configuration: ButtonStyleConfiguration
    let isOn: Bool
    @Environment(\.isEnabled) private var isEnabled
    @State private var hovering = false

    var body: some View {
        configuration.label
            .padding(.horizontal, Space.s10)
            .frame(maxWidth: .infinity, minHeight: Metrics.ctl, alignment: .leading)
            .background(fill, in: RoundedRectangle(cornerRadius: Radius.ctl, style: .continuous))
            .contentShape(Rectangle())
            .onHover { hovering = $0 }
    }

    private var fill: Color {
        if isOn { return Palette.acc }
        return hovering && isEnabled || configuration.isPressed ? Palette.hover : .clear
    }
}
