import SwiftUI

/// The mini calendar inside the palette. Arrows move the day and week, ⇥ picks an item.
struct CalendarBoardScreen: PaletteScreen {
    let controller: MiniCalendarController
    let vm: PaletteState

    private var model: MiniCalendarModel { controller.model }

    var rows: [BoardItem] {
        let query = vm.query.trimmingCharacters(in: .whitespaces)
        guard !query.isEmpty else { return model.listed }
        return model.listed.filter { $0.title.localizedCaseInsensitiveContains(query) }
    }

    var actsWithoutRows: Bool { true }

    var primaryActionTitle: String {
        guard let item = item(at: vm.selection) else { return String(localized: "New Event") }
        if item.reminder != nil { return String(localized: "Open in Reminders") }
        return item.meeting?.link == nil
            ? String(localized: "Open in Calendar") : String(localized: "Join Meeting")
    }

    private func item(at selection: Int) -> BoardItem? {
        let rows = rows
        return rows.indices.contains(selection) ? rows[selection] : nil
    }

    func activate(at selection: Int) {
        guard let item = item(at: selection) else {
            controller.newItemFromPalette()
            return
        }
        controller.activate(item)
    }

    func secondary(at selection: Int) -> Bool {
        guard let meeting = item(at: selection)?.meeting, meeting.link != nil else { return false }
        controller.copyLink(meeting)
        return true
    }

    /// With nothing typed the arrows move across the grid; a query leaves them to the list.
    func move(_ delta: Int, axis: PaletteAxis, from selection: Int) -> Int? {
        guard vm.query.isEmpty else { return nil }
        model.move(days: axis == .horizontal ? delta : delta * MonthGrid.columns)
        return 0
    }

    func tab(at selection: Int, backwards: Bool) -> Bool {
        let count = rows.count
        if count > 0 { vm.selection = (selection + (backwards ? -1 : 1) + count) % count }
        return true
    }

    func perform(_ shortcut: PaletteShortcut, at selection: Int) -> Bool {
        switch shortcut {
        case .previousMonth: model.move(months: -1)
        case .nextMonth: model.move(months: 1)
        case .newItem: controller.newItemFromPalette()
        case .openInApp:
            guard let meeting = item(at: selection)?.meeting else {
                controller.openCalendarApp()
                return true
            }
            controller.openInCalendar(meeting)
        case .commandDelete:
            guard let item = item(at: selection) else { return false }
            controller.delete(item)
        default: return false
        }
        return true
    }

    func actions(at selection: Int) -> PopoverMenuContent? {
        var items: [PopoverMenuItem] = []
        let item = item(at: selection)
        if let meeting = item?.meeting, meeting.link != nil {
            items.append(
                PopoverMenuItem(
                    title: String(localized: "Join Meeting"), systemImage: "video.fill", shortcut: "↵"
                ) { controller.activate(BoardItem(source: .event(meeting))) })
            items.append(
                PopoverMenuItem(
                    title: String(localized: "Copy Meeting Link"), systemImage: "link", shortcut: "⌘↵"
                ) { controller.copyLink(meeting) })
        }
        if let reminder = item?.reminder {
            items.append(
                PopoverMenuItem(
                    title: String(localized: "Mark as Completed"), systemImage: "checkmark.circle"
                ) { controller.complete(reminder) })
        }
        items.append(
            PopoverMenuItem(
                title: String(localized: "New Event"), systemImage: "plus", startsSection: true,
                shortcut: "⌘N"
            ) { controller.newItemFromPalette() })
        items.append(
            PopoverMenuItem(
                title: String(localized: "Open in Calendar"), systemImage: "calendar", shortcut: "⌘O"
            ) { _ = perform(.openInApp, at: selection) })
        items.append(
            PopoverMenuItem(
                title: String(localized: "Previous Month"), systemImage: "chevron.left", shortcut: "⌘["
            ) { model.move(months: -1) })
        items.append(
            PopoverMenuItem(
                title: String(localized: "Next Month"), systemImage: "chevron.right", shortcut: "⌘]"
            ) { model.move(months: 1) })
        if let item {
            items.append(
                PopoverMenuItem(
                    title: String(localized: "Delete"), systemImage: "trash", startsSection: true,
                    shortcut: "⌘⌫", isDestructive: true
                ) { controller.delete(item) })
        }
        return PopoverMenuContent(header: item?.title ?? String(localized: "Calendar"), items: items)
    }

    func body(selection: Int, scroll: ScrollIntent) -> AnyView {
        AnyView(
            CalendarBoardView(
                controller: controller, highlightedID: item(at: selection)?.id,
                select: { item in
                    if let index = rows.firstIndex(where: { $0.id == item.id }) { vm.selection = index }
                })
                .environment(controller.calendarCoordinator))
    }
}

/// The month beside the listed days, which the palette's width has room for.
private struct CalendarBoardView: View {
    let controller: MiniCalendarController
    let highlightedID: String?
    let select: (BoardItem) -> Void

    @Environment(\.metrics) private var metrics

    var body: some View {
        HStack(alignment: .top, spacing: metrics.spacing.xl) {
            MiniCalendarMonthView(controller: controller) { controller.newItemFromPalette() }
            ScrollView {
                MiniCalendarListView(
                    controller: controller, highlightedID: highlightedID ?? "", onSelect: select)
            }
        }
        .padding(.horizontal, metrics.spacing.xl)
        .padding(.vertical, metrics.spacing.md)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .modifier(MiniCalendarRefresh(controller: controller))
    }
}
