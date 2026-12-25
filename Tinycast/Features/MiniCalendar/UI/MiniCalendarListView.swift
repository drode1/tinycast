import SwiftUI

/// The listed days, each with its events and reminders.
struct MiniCalendarListView: View {
    let controller: MiniCalendarController
    /// The palette drives the highlight itself; nil reads the model's.
    var highlightedID: String?
    /// Set where the highlight lives outside the model, as in the palette.
    var onSelect: ((BoardItem) -> Void)?

    @Environment(AppSettings.self) private var settings
    @Environment(CalendarCoordinator.self) private var coordinator: CalendarCoordinator?
    @Environment(MeetingClock.self) private var clock
    @Environment(\.metrics) private var metrics

    private var model: MiniCalendarModel { controller.model }

    var body: some View {
        let calendar = model.calendar
        VStack(alignment: .leading, spacing: metrics.spacing.xs) {
            ForEach(model.days) { day in
                header(day.date, calendar: calendar)
                if day.items.isEmpty {
                    Text("Nothing scheduled")
                        .font(metrics.typography.keyCap)
                        .foregroundStyle(Theme.Colors.textSecondary)
                        .padding(.horizontal, metrics.spacing.sm)
                }
                ForEach(day.items) { item in
                    row(item)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func select(_ item: BoardItem) {
        model.selectedItemID = item.id
        onSelect?(item)
    }

    private func header(_ date: Date, calendar: Calendar) -> some View {
        HStack {
            Group {
                if calendar.isDateInToday(date) {
                    Text("Today")
                } else if calendar.isDateInTomorrow(date) {
                    Text("Tomorrow")
                } else {
                    Text(date.formatted(calendar.formatStyle.weekday(.wide)))
                }
            }
            .font(metrics.typography.rowTrailing.weight(.semibold))
            Spacer()
            Text(date.formatted(calendar.formatStyle.month(.abbreviated).day()))
                .font(metrics.typography.keyCap)
                .foregroundStyle(Theme.Colors.textSecondary)
        }
        .padding(.horizontal, metrics.spacing.sm)
        .padding(.top, metrics.spacing.xs)
    }

    private func row(_ item: BoardItem) -> some View {
        let selected = item.id == (highlightedID ?? model.selectedItemID)
        return HStack(alignment: .firstTextBaseline, spacing: metrics.spacing.sm) {
            marker(item)
            VStack(alignment: .leading, spacing: 0) {
                Text(item.title)
                    .font(metrics.typography.rowTrailing)
                    .lineLimit(2)
                Text(time(of: item))
                    .font(metrics.typography.keyCap)
                    .foregroundStyle(Theme.Colors.textSecondary)
            }
            Spacer(minLength: metrics.spacing.xs)
            if let meeting = item.meeting, let link = meeting.link {
                MiniCalendarButton(symbol: link.provider.sfSymbol, label: "Join Meeting") {
                    controller.activate(item)
                }
            }
        }
        .opacity(item.isPast(now: clock.now) ? 0.5 : 1)
        .padding(.horizontal, metrics.spacing.sm)
        .padding(.vertical, metrics.spacing.xxs)
        .background(
            RoundedRectangle(cornerRadius: metrics.radius.row, style: .continuous)
                .fill(selected ? Theme.Colors.selection : Color.clear)
        )
        .contentShape(Rectangle())
        .onTapGesture { select(item) }
        .simultaneousGesture(TapGesture(count: 2).onEnded { controller.activate(item) })
        .contextMenu { menu(for: item) }
    }

    @ViewBuilder
    private func marker(_ item: BoardItem) -> some View {
        let color = item.color?.color ?? Theme.Colors.textSecondary
        if let reminder = item.reminder {
            Button {
                controller.complete(reminder)
            } label: {
                Image(systemName: "circle").foregroundStyle(color)
            }
            .buttonStyle(.plain)
            .help("Mark as Completed")
            .accessibilityLabel("Mark as Completed")
        } else {
            Circle()
                .fill(color)
                .frame(width: metrics.size.colorDot, height: metrics.size.colorDot)
                .accessibilityHidden(true)
        }
    }

    private func time(of item: BoardItem) -> String {
        if item.isAllDay { return String(localized: "All day") }
        switch item.source {
        case .event(let meeting): return MeetingTimeFormat.range(of: meeting)
        case .reminder(let reminder): return MeetingTimeFormat.clock(reminder.due)
        }
    }

    @ViewBuilder
    private func menu(for item: BoardItem) -> some View {
        switch item.source {
        case .event(let meeting):
            if meeting.link != nil {
                Button("Join Meeting") { controller.activate(item) }
                Button("Copy Meeting Link") { controller.copyLink(meeting) }
            }
            Button("Open in Calendar") { controller.openInCalendar(meeting) }
            if let coordinator, coordinator.menuBarEvent?.id == meeting.id {
                Button("Dismiss Event") { coordinator.dismissMenuBarEvent(meeting) }
            }
        case .reminder(let reminder):
            Button("Mark as Completed") { controller.complete(reminder) }
            Button("Open in Reminders") { controller.openRemindersApp() }
        }
        Divider()
        Button("Delete", role: .destructive) { controller.delete(item) }
    }
}
