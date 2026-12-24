import Foundation

/// A reminder with a due date, flattened out of EventKit like a `MeetingEvent`.
struct BoardReminder: Identifiable, Hashable, Sendable {
    let id: String
    let title: String
    let due: Date
    let hasTime: Bool
    let color: MeetingEvent.CalendarColor?
}

/// One line of the mini calendar: an event or a reminder.
struct BoardItem: Identifiable, Hashable, Sendable {
    enum Source: Hashable, Sendable {
        case event(MeetingEvent)
        case reminder(BoardReminder)
    }

    let source: Source

    var id: String {
        switch source {
        case .event(let meeting): meeting.id
        case .reminder(let reminder): "reminder:" + reminder.id
        }
    }

    var title: String {
        switch source {
        case .event(let meeting): meeting.title
        case .reminder(let reminder): reminder.title
        }
    }

    var start: Date {
        switch source {
        case .event(let meeting): meeting.start
        case .reminder(let reminder): reminder.due
        }
    }

    var end: Date {
        switch source {
        case .event(let meeting): meeting.end
        case .reminder(let reminder): reminder.due
        }
    }

    var isAllDay: Bool {
        switch source {
        case .event(let meeting): meeting.isAllDay
        case .reminder(let reminder): !reminder.hasTime
        }
    }

    var color: MeetingEvent.CalendarColor? {
        switch source {
        case .event(let meeting): meeting.calendarColor
        case .reminder(let reminder): reminder.color
        }
    }

    var meeting: MeetingEvent? {
        guard case .event(let meeting) = source else { return nil }
        return meeting
    }

    var reminder: BoardReminder? {
        guard case .reminder(let reminder) = source else { return nil }
        return reminder
    }

    /// Over and done, which the list draws faded. A reminder stays due until it is checked off.
    func isPast(now: Date) -> Bool { reminder == nil && !isAllDay && end <= now }
}

/// The items of one listed day.
struct BoardDay: Identifiable, Equatable, Sendable {
    let date: Date
    let items: [BoardItem]

    var id: Date { date }
}

/// Which items fall on which day. Every surface of the mini calendar asks here.
enum BoardAgenda {
    static let dotLimit = 3

    static func occurs(_ item: BoardItem, on day: Date, calendar: Calendar) -> Bool {
        let start = calendar.startOfDay(for: day)
        guard let end = calendar.date(byAdding: .day, value: 1, to: start) else { return false }
        // A zero-length item belongs to the day it starts on, which the overlap test would miss.
        guard item.end > item.start else { return item.start >= start && item.start < end }
        return item.start < end && item.end > start
    }

    /// All-day items first, then by start.
    static func items(on day: Date, from items: [BoardItem], calendar: Calendar) -> [BoardItem] {
        items
            .filter { occurs($0, on: day, calendar: calendar) }
            .sorted { lhs, rhs in
                if lhs.isAllDay != rhs.isAllDay { return lhs.isAllDay }
                if lhs.start != rhs.start { return lhs.start < rhs.start }
                return lhs.title.localizedStandardCompare(rhs.title) == .orderedAscending
            }
    }

    /// The colours of a day's dots, one per calendar colour.
    static func dots(
        on day: Date, from items: [BoardItem], calendar: Calendar
    ) -> [MeetingEvent.CalendarColor?] {
        var seen: [MeetingEvent.CalendarColor?] = []
        for item in Self.items(on: day, from: items, calendar: calendar) where !seen.contains(item.color) {
            seen.append(item.color)
            if seen.count == dotLimit { break }
        }
        return seen
    }

    /// The selected day is always listed; a later one only when it has something.
    static func days(
        from day: Date, count: Int, items: [BoardItem], calendar: Calendar
    ) -> [BoardDay] {
        let first = calendar.startOfDay(for: day)
        return (0..<max(1, count)).compactMap { offset in
            guard let date = calendar.date(byAdding: .day, value: offset, to: first) else { return nil }
            let found = Self.items(on: date, from: items, calendar: calendar)
            guard offset == 0 || !found.isEmpty else { return nil }
            return BoardDay(date: date, items: found)
        }
    }
}
