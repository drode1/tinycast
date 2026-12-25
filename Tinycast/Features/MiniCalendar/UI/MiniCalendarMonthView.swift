import SwiftUI

/// The month's header and grid: event dots, shaded weekdays and a line around the month.
struct MiniCalendarMonthView: View {
    static let cellWidth: CGFloat = 26
    static let cellHeight: CGFloat = 25
    static let weekNumberWidth: CGFloat = 20

    let controller: MiniCalendarController
    /// A double click on a day; each surface has its own form.
    let newItem: () -> Void

    @Environment(AppSettings.self) private var settings
    @Environment(MeetingClock.self) private var clock
    @Environment(\.metrics) private var metrics

    private var model: MiniCalendarModel { controller.model }
    private var cell: CGSize {
        CGSize(width: metrics.scaled(Self.cellWidth), height: metrics.scaled(Self.cellHeight))
    }
    private var weekColumnWidth: CGFloat { metrics.scaled(Self.weekNumberWidth) }

    var body: some View {
        let calendar = model.calendar
        let grid = model.grid
        VStack(spacing: metrics.spacing.xs) {
            header(grid)
            HStack(spacing: 0) {
                if settings.miniCalendarShowsWeekNumbers {
                    Color.clear.frame(width: weekColumnWidth, height: 0)
                }
                weekdays(calendar)
            }
            HStack(alignment: .top, spacing: 0) {
                if settings.miniCalendarShowsWeekNumbers { weekNumbers(grid, calendar: calendar) }
                cells(grid, calendar: calendar)
            }
        }
        .fixedSize()
    }

    private func header(_ grid: MonthGrid) -> some View {
        HStack(spacing: metrics.spacing.sm) {
            Text(grid.month.formatted(model.calendar.formatStyle.month(.abbreviated).year()))
                .font(metrics.typography.rowTitle.weight(.semibold))
            Spacer(minLength: metrics.spacing.md)
            MiniCalendarButton(symbol: "chevron.left", label: "Previous Month") {
                model.move(months: -1)
            }
            MiniCalendarButton(symbol: "circle.fill", label: "Today") { model.goToToday() }
            MiniCalendarButton(symbol: "chevron.right", label: "Next Month") { model.move(months: 1) }
        }
        .padding(.horizontal, metrics.spacing.xs)
    }

    private func weekdays(_ calendar: Calendar) -> some View {
        let symbols = calendar.veryShortStandaloneWeekdaySymbols
        return HStack(spacing: 0) {
            ForEach(0..<MonthGrid.columns, id: \.self) { column in
                Text(symbols[(calendar.firstWeekday - 1 + column) % symbols.count])
                    .font(metrics.typography.keyCap.weight(.medium))
                    .foregroundStyle(Theme.Colors.textSecondary)
                    .frame(width: cell.width)
            }
        }
    }

    private func weekNumbers(_ grid: MonthGrid, calendar: Calendar) -> some View {
        VStack(spacing: 0) {
            ForEach(0..<grid.rows, id: \.self) { row in
                Text(verbatim: "\(calendar.component(.weekOfYear, from: grid.days[row * MonthGrid.columns]))")
                    .font(metrics.typography.keyCap)
                    .foregroundStyle(Theme.Colors.textTertiary)
                    .frame(width: weekColumnWidth, height: cell.height)
            }
        }
    }

    private func cells(_ grid: MonthGrid, calendar: Calendar) -> some View {
        let dots = model.dots
        let now = clock.now
        return ZStack(alignment: .topLeading) {
            HStack(spacing: 0) {
                ForEach(0..<MonthGrid.columns, id: \.self) { column in
                    let weekday = (calendar.firstWeekday - 1 + column) % MonthGrid.columns
                    Rectangle()
                        .fill(
                            settings.miniCalendarHighlightedDays & (1 << weekday) != 0
                                ? Theme.Colors.cardFill : Color.clear
                        )
                        .frame(width: cell.width)
                }
            }
            VStack(spacing: 0) {
                ForEach(0..<grid.rows, id: \.self) { row in
                    HStack(spacing: 0) {
                        ForEach(0..<MonthGrid.columns, id: \.self) { column in
                            let index = row * MonthGrid.columns + column
                            let day = grid.days[index]
                            dayCell(
                                day, inMonth: grid.monthIndices.contains(index),
                                isToday: calendar.isDate(day, inSameDayAs: now),
                                isSelected: calendar.isDate(day, inSameDayAs: model.selected),
                                dots: dots[day] ?? [],
                                number: calendar.component(.day, from: day))
                        }
                    }
                }
            }
            MonthOutline(corners: grid.outline, cell: cell)
                .stroke(Theme.Colors.textSecondary, lineWidth: 1.5)
                .allowsHitTesting(false)
        }
        .frame(width: cell.width * CGFloat(MonthGrid.columns), height: cell.height * CGFloat(grid.rows))
    }

    private func dayCell(
        _ day: Date, inMonth: Bool, isToday: Bool, isSelected: Bool,
        dots: [MeetingEvent.CalendarColor?], number: Int
    ) -> some View {
        let shape = RoundedRectangle(cornerRadius: metrics.radius.keyCap, style: .continuous)
        return VStack(spacing: metrics.spacing.xxs) {
            Text(verbatim: "\(number)")
                .font(metrics.typography.rowTrailing)
                .monospacedDigit()
            HStack(spacing: metrics.spacing.xxs) {
                ForEach(Array(dots.enumerated()), id: \.offset) { _, color in
                    Circle()
                        .fill(color?.color ?? Theme.Colors.textSecondary)
                        .frame(width: metrics.scaled(3), height: metrics.scaled(3))
                }
            }
            .frame(height: metrics.scaled(3))
        }
        .opacity(inMonth ? 1 : 0.4)
        .frame(width: cell.width, height: cell.height)
        .background(shape.fill(isSelected ? Theme.Colors.selection : Color.clear).padding(1))
        .overlay {
            if isToday { shape.strokeBorder(Theme.Colors.brand, lineWidth: 2).padding(1) }
        }
        .contentShape(Rectangle())
        // A double-tap gesture would hold each single click back until it ruled itself out.
        .onRowClick(
            select: {
                // The first click may turn the month, so a second one keeps what it selected.
                if (NSApp.currentEvent?.clickCount ?? 1) < 2 { model.select(day) }
            },
            activate: newItem)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(day, style: .date))
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
        .accessibilityAction { model.select(day) }
    }
}

private struct MonthOutline: Shape {
    let corners: [MonthGrid.Corner]
    let cell: CGSize

    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.addLines(
            corners.map {
                CGPoint(x: CGFloat($0.column) * cell.width, y: CGFloat($0.row) * cell.height)
            })
        path.closeSubpath()
        return path
    }
}

struct MiniCalendarButton: View {
    let symbol: String
    let label: LocalizedStringKey
    let action: () -> Void

    @Environment(\.metrics) private var metrics
    @State private var hovered = false

    var body: some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(metrics.typography.rowTrailing)
                .frame(width: metrics.scaled(20), height: metrics.scaled(20))
                .background(
                    RoundedRectangle(cornerRadius: metrics.radius.keyCap, style: .continuous)
                        .fill(hovered ? Theme.Colors.controlHover : Color.clear))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .foregroundStyle(Theme.Colors.textSecondary)
        .onHover { hovered = $0 }
        .help(Text(label))
        .accessibilityLabel(Text(label))
    }
}
