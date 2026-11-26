import AppKit
import SwiftUI

/// Каркас окна по прототипу M6: боковая панель 216 слева, справа раздел. Дровер и листы
/// закрывают всё окно затемнением с размытием; под ним ничего не нажимается, фокус
/// клавиатуры и VoiceOver туда не уходят.
struct ShellLayout<Sidebar: View, Main: View, Drawer: View>: View {
    let isDrawerOpen: Bool
    /// Открыт системный лист: затемнение то же, но дровера нет и клик по фону ничего не делает.
    var isSheetOpen = false
    let onCloseDrawer: () -> Void
    @ViewBuilder let sidebar: Sidebar
    @ViewBuilder let main: Main
    @ViewBuilder let drawer: Drawer

    private var covered: Bool { isDrawerOpen || isSheetOpen }

    var body: some View {
        ZStack(alignment: .trailing) {
            HStack(spacing: 0) {
                sidebar
                    .frame(width: Metrics.sidebar)
                    .frame(maxHeight: .infinity)
                    .background(Palette.side)
                    .overlay(alignment: .trailing) { Palette.line.frame(width: 1) }
                main
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .blur(radius: covered ? 3 : 0)
            .disabled(covered)
            .accessibilityHidden(covered)
            .environment(\.underScrim, covered)

            if covered {
                Palette.scrim
                    .contentShape(Rectangle())
                    .onTapGesture { if isDrawerOpen { onCloseDrawer() } }
                    .accessibilityHidden(true)
                    .transition(.opacity)
            }

            if isDrawerOpen {
                drawer
                    .frame(width: Metrics.drawer)
                    .frame(maxHeight: .infinity)
                    .transition(.move(edge: .trailing).combined(with: .opacity))
            }
        }
        .animation(.easeOut(duration: 0.18), value: isDrawerOpen)
        .animation(.easeOut(duration: 0.16), value: isSheetOpen)
        .background(WindowBackground())
        .ignoresSafeArea()
    }
}

/// Фон окна: эллипс `bg1 → bg2 → bg3` с центром чуть выше середины, как в прототипе.
struct WindowBackground: View {
    var body: some View {
        EllipticalGradient(
            stops: [.init(color: Palette.bg1, location: 0),
                    .init(color: Palette.bg2, location: 0.62),
                    .init(color: Palette.bg3, location: 1)],
            center: UnitPoint(x: 0.5, y: 0.35),
            endRadiusFraction: 0.75
        )
    }
}

/// Пустое место панели инструментов ведёт себя как заголовок окна: тянет окно,
/// двойной клик — развернуть (по системной настройке).
struct WindowDragArea: NSViewRepresentable {
    func makeNSView(context: Context) -> NSView { DragView() }
    func updateNSView(_ nsView: NSView, context: Context) {}

    private final class DragView: NSView {
        override var mouseDownCanMoveWindow: Bool { true }

        override func mouseDown(with event: NSEvent) {
            guard let window else { return }
            if event.clickCount == 2 {
                let action = UserDefaults.standard.string(forKey: "AppleActionOnDoubleClick") ?? "Maximize"
                switch action {
                case "Minimize": window.performMiniaturize(nil)
                case "None": break
                default: window.performZoom(nil)
                }
            } else {
                window.performDrag(with: event)
            }
        }
    }
}

extension NSMenu {
    /// Пункт верхнего меню с подменю.
    func addItem(submenu: NSMenu, title: String) {
        let item = NSMenuItem(title: title, action: nil, keyEquivalent: "")
        item.submenu = submenu
        addItem(item)
    }
}
