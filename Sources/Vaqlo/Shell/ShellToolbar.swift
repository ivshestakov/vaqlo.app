import SwiftUI

/// Панель инструментов раздела, 60 pt: слева заголовок и подпись, справа действия.
/// Пустое место тянет окно, как заголовок.
struct ShellToolbar<Actions: View>: View {
    let title: String
    var subtitle: String?
    @ViewBuilder let actions: Actions
    @Environment(\.isSnapshot) private var isSnapshot

    var body: some View {
        HStack(spacing: Space.s6) {
            HStack(alignment: .firstTextBaseline, spacing: Space.s10) {
                Text(title)
                    .typeStyle(.titleWindow)
                    .foregroundStyle(Palette.ink)
                    .lineLimit(1)
                    .fixedSize()
                    .accessibilityAddTraits(.isHeader)
                if let subtitle {
                    Text(subtitle)
                        .typeStyle(.body)
                        .foregroundStyle(Palette.ink2)
                        .lineLimit(1)
                        .truncationMode(.tail)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .allowsHitTesting(false)  // заголовок не мешает тянуть окно
            actions
        }
        .padding(.leading, Space.s20)
        .padding(.trailing, Space.s16)
        .frame(height: Metrics.toolbar)
        .background { if !isSnapshot { WindowDragArea() } }
    }
}

/// Разделитель групп кнопок: черта 1×20.
struct ToolbarGap: View {
    var body: some View {
        Palette.line.frame(width: 1, height: 20).padding(.horizontal, Space.s4)
    }
}

/// Поиск раздела: иконка, по ней или ⌘F — поле. Крестик и Esc закрывают поле и очищают запрос.
struct ToolbarSearch: View {
    let placeholder: String
    @Binding var text: String
    @Binding var isOpen: Bool
    @FocusState private var focused: Bool

    private static let fieldText = TypeStyle(family: .sans, size: 12.5, lineHeight: 18, weight: 400, trackingEm: 0)

    var body: some View {
        Group {
            if isOpen || !text.isEmpty {
                HStack(spacing: Space.s6) {
                    Image(systemName: "magnifyingglass").font(.system(size: 13)).foregroundStyle(Palette.ink2)
                    TextField(placeholder, text: $text)
                        .textFieldStyle(.plain)
                        .typeStyle(Self.fieldText)
                        .foregroundStyle(Palette.ink)
                        .focused($focused)
                        .onExitCommand(perform: close)
                    IconButton(L("tb.search.close"), systemImage: "xmark", kind: .ghost, size: .small, action: close)
                }
                .padding(.leading, Space.s10)
                .padding(.trailing, Space.s4)
                .frame(width: 230, height: Metrics.ctl)
                .background(Palette.field, in: RoundedRectangle(cornerRadius: Radius.ctl, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: Radius.ctl, style: .continuous)
                        .strokeBorder(focused ? Palette.acc : Palette.line)
                }
                .onAppear { focused = true }
            } else {
                IconButton("\(placeholder) ⌘F", systemImage: "magnifyingglass") { isOpen = true }
            }
        }
        .background {
            // ⌘F работает и когда поле уже открыто: возвращает в него фокус.
            Button("") { isOpen = true; focused = true }
                .keyboardShortcut("f", modifiers: .command)
                .opacity(0)
                .frame(width: 0, height: 0)
                .accessibilityHidden(true)
        }
    }

    private func close() {
        text = ""
        isOpen = false
    }
}

/// Кнопка записи: точка `rec`, во время записи — `rust` с таймером.
struct RecordButton: View {
    /// Начало идущей записи; nil — не пишем.
    let recordingSince: Date?
    let hotKey: String
    let action: () -> Void

    var body: some View {
        if let start = recordingSince {
            Button(action: action) {
                HStack(spacing: Space.s6) {
                    Image(systemName: "stop.fill").font(.system(size: 11))
                    TimelineView(.periodic(from: .now, by: 1)) { context in
                        Text(Self.elapsed(from: start, to: context.date)).typeStyle(.numStrong)
                    }
                }
            }
            .buttonStyle(RecordingButtonStyle())
            .help("\(L("menu.stop")) \(hotKey)")
            .accessibilityLabel(L("menu.stop"))
        } else {
            Button(action: action) {
                Label {
                    Text(L("menu.start"))
                } icon: {
                    Circle().fill(Palette.rec).frame(width: 10, height: 10)
                }
            }
            .buttonStyle(IconButtonStyle())
            .help("\(L("menu.start")) \(hotKey)")
        }
    }

    /// «07:42», после часа — «1:07:42».
    static func elapsed(from start: Date, to now: Date) -> String {
        let seconds = max(0, Int(now.timeIntervalSince(start)))
        let h = seconds / 3600, m = seconds % 3600 / 60, s = seconds % 60
        return h > 0 ? String(format: "%d:%02d:%02d", h, m, s) : String(format: "%02d:%02d", m, s)
    }
}

private struct RecordingButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        let pressed = configuration.isPressed
        configuration.label
            .foregroundStyle(Palette.rustInk)
            .padding(.horizontal, Space.s10)
            .frame(height: Metrics.ctl)
            .surface(Palette.rust, radius: Radius.ctl,
                     shadow: pressed ? Shadows.button.shifted(y: -1) : Shadows.button)
            .offset(y: pressed ? 1 : 0)
            .contentShape(Rectangle())
    }
}
