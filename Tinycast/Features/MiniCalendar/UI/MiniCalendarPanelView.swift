import SwiftUI

/// The panel under the menu bar item: the month, its buttons, then the days or the form.
struct MiniCalendarPanelView: View {
    let controller: MiniCalendarController

    @Environment(\.metrics) private var metrics

    private var model: MiniCalendarModel { controller.model }
    private var listLimit: CGFloat { metrics.scaled(240) }
    private var formWidth: CGFloat { metrics.scaled(230) }

    var body: some View {
        content
            .padding(metrics.spacing.xl)
            .background(Theme.Colors.panelScrim)
            .glassEffect(.regular, in: shape)
            .clipShape(shape)
            .focusEffectDisabled()
            .fixedSize()
            .onGeometryChange(for: CGSize.self) {
                $0.size
            } action: {
                controller.resize(to: $0)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            .environment(controller.calendarCoordinator)
            .modifier(MiniCalendarRefresh(controller: controller))
    }

    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: metrics.radius.menuPanel, style: .continuous)
    }

    @ViewBuilder private var content: some View {
        if let draft = model.draft {
            MiniCalendarEditorView(
                controller: controller,
                draft: Binding(get: { model.draft ?? draft }, set: { model.draft = $0 })
            )
            .frame(width: formWidth)
        } else {
            VStack(spacing: metrics.spacing.md) {
                MiniCalendarMonthView(controller: controller)
                toolbar
                Divider()
                ScrollView {
                    MiniCalendarListView(controller: controller)
                }
                .frame(maxHeight: listLimit)
            }
            .fixedSize(horizontal: true, vertical: false)
        }
    }

    private var toolbar: some View {
        HStack(spacing: metrics.spacing.sm) {
            MiniCalendarButton(symbol: "plus", label: "New Event") { controller.perform(.newItem) }
            Spacer()
            MiniCalendarButton(symbol: model.isPinned ? "pin.fill" : "pin", label: "Keep Open") {
                controller.perform(.togglePin)
            }
            MiniCalendarButton(symbol: "calendar", label: "Open in Calendar") {
                controller.openCalendarApp()
            }
            MiniCalendarButton(symbol: "gearshape", label: "Calendar Settings…") {
                controller.showSettings()
            }
        }
    }
}

/// Re-reads when the store or a setting that shapes the window changes, on either surface.
struct MiniCalendarRefresh: ViewModifier {
    let controller: MiniCalendarController

    @Environment(AppSettings.self) private var settings
    @Environment(CalendarStore.self) private var store

    func body(content: Content) -> some View {
        content
            .onAppear { controller.model.refresh() }
            .onChange(of: store.revision) { controller.model.refresh() }
            .onChange(of: settings.miniCalendarFirstWeekday) { controller.model.refresh() }
            .onChange(of: settings.miniCalendarRows) { controller.model.refresh() }
            .onChange(of: settings.miniCalendarListDays) { controller.model.refresh() }
    }
}
