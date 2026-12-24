import Foundation

/// The weeks a month view draws, starting with the week that holds the first of the month.
struct MonthGrid: Equatable, Sendable {
    /// A point on the month outline, in cell units from the grid's top leading corner.
    struct Corner: Equatable, Sendable {
        let column: Int
        let row: Int
    }

    static let columns = 7
    static let rowRange = 6...8

    let month: Date
    /// Start of every drawn day, row by row.
    let days: [Date]
    /// Where the month itself sits inside `days`.
    let monthIndices: ClosedRange<Int>
    /// The drawn days as one query window.
    let interval: DateInterval

    init(containing date: Date, rows: Int, calendar: Calendar) {
        let month = calendar.dateInterval(of: .month, for: date)?.start ?? date
        let weekday = calendar.component(.weekday, from: month)
        let lead = (weekday - calendar.firstWeekday + Self.columns) % Self.columns
        let length = calendar.range(of: .day, in: .month, for: month)?.count ?? 30
        let count = min(max(rows, Self.rowRange.lowerBound), Self.rowRange.upperBound) * Self.columns
        let first = calendar.startOfDay(
            for: calendar.date(byAdding: .day, value: -lead, to: month) ?? month)

        self.month = month
        days = (0..<count).map { offset in
            calendar.startOfDay(for: calendar.date(byAdding: .day, value: offset, to: first) ?? first)
        }
        monthIndices = lead...(lead + length - 1)
        let end = calendar.date(byAdding: .day, value: count, to: first) ?? first
        interval = DateInterval(start: first, end: max(first, end))
    }

    var rows: Int { days.count / Self.columns }

    /// The corners around the month's own cells, clockwise from the first day.
    var outline: [Corner] {
        let width = Self.columns
        let firstRow = monthIndices.lowerBound / width
        let firstColumn = monthIndices.lowerBound % width
        let lastRow = monthIndices.upperBound / width
        let lastColumn = monthIndices.upperBound % width
        let points = [
            Corner(column: firstColumn, row: firstRow),
            Corner(column: width, row: firstRow),
            Corner(column: width, row: lastRow),
            Corner(column: lastColumn + 1, row: lastRow),
            Corner(column: lastColumn + 1, row: lastRow + 1),
            Corner(column: 0, row: lastRow + 1),
            Corner(column: 0, row: firstRow + 1),
            Corner(column: firstColumn, row: firstRow + 1)
        ]
        // A month starting or ending on a week's edge folds two corners into one.
        var unique: [Corner] = []
        for point in points where unique.last != point { unique.append(point) }
        return unique
    }
}
