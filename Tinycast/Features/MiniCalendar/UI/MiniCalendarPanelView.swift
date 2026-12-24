import SwiftUI

/// The panel under the menu bar item: the month, its buttons, then the days or the form.
struct MiniCalendarPanelView: View {
    let controller: MiniCalendarController

    @Environment(AppSettings.self) private var settings
    @Environment(\.metrics) private var metrics
    @State private var listHeight: CGFloat = 0

    private var model: MiniCalendarModel { controller.model }
    private var listLimit: CGFloat { metrics.scaled(190) }
    private var formWidth: CGFloat { metrics.scaled(210) }

    /// The grid's width, so a long title wraps rather than widening the panel.
    private var monthWidth: CGFloat {
        let weekNumbers =
            settings.miniCalendarShowsWeekNumbers
            ? metrics.scaled(MiniCalendarMonthView.weekNumberWidth) : 0
        return metrics.scaled(MiniCalendarMonthView.cellWidth) * CGFloat(MonthGrid.columns) + weekNumbers
    }

    var body: some View {
        content
            .padding(metrics.spacing.lg)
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
                MiniCalendarMonthView(controller: controller) { controller.perform(.newItem) }
                toolbar
                Divider()
                // A scroll view has no height of its own, so it follows its content to a cap.
                ScrollView {
                    MiniCalendarListView(controller: controller)
                        .onGeometryChange(for: CGFloat.self) {
                            $0.size.height
                        } action: {
                            listHeight = $0
                        }
                }
                .frame(height: min(listHeight, listLimit))
            }
            .frame(width: monthWidth)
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
