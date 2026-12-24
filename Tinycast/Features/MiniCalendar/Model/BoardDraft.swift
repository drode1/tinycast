import Foundation

/// When to be told, as minutes before the start.
enum BoardAlert: Int, CaseIterable, Identifiable, Sendable {
    case none = -1
    case atStart = 0
    case fiveMinutes = 5
    case tenMinutes = 10
    case fifteenMinutes = 15
    case thirtyMinutes = 30
    case oneHour = 60
    case oneDay = 1440

    var id: Int { rawValue }
}

/// What the mini calendar's form collects before anything is written.
struct BoardDraft: Equatable, Sendable {
    enum Kind: CaseIterable, Sendable {
        case event
        case reminder
    }

    /// An all-day item has no start of its own, so its alert counts from this hour.
    static let allDayAlertHour = 9
    static let durations = [15, 30, 45, 60, 90, 120]

    var kind = Kind.event
    var title = ""
    var start: Date
    var durationMinutes = 60
    var isAllDay = false
    /// Nil writes to the system's default calendar or reminder list.
    var calendarID: String?
    var alert = BoardAlert.atStart

    var trimmedTitle: String { title.trimmingCharacters(in: .whitespacesAndNewlines) }

    var isValid: Bool { !trimmedTitle.isEmpty }

    var end: Date { start.addingTimeInterval(TimeInterval(durationMinutes * 60)) }

    /// Seconds from the start of an event to its alarm; nil for no alarm.
    var alarmOffset: TimeInterval? {
        guard alert != .none else { return nil }
        let base = isAllDay ? Self.allDayAlertHour * 3600 : 0
        return TimeInterval(base - alert.rawValue * 60)
    }

    /// Times the palette's form offers, as minutes past midnight; nil is all day.
    static let timeChoices: [Int?] = [nil] + stride(from: 0, to: 24 * 60, by: 30).map { $0 }

    func minuteOfDay(in calendar: Calendar) -> Int? {
        guard !isAllDay else { return nil }
        return calendar.component(.hour, from: start) * 60 + calendar.component(.minute, from: start)
    }

    mutating func setTime(_ minutes: Int?, calendar: Calendar) {
        isAllDay = minutes == nil
        guard let minutes else { return }
        start =
            calendar.date(bySettingHour: minutes / 60, minute: minutes % 60, second: 0, of: start) ?? start
    }

    /// Moves to another day and keeps the time.
    mutating func setDay(_ day: Date, calendar: Calendar) {
        let time = calendar.dateComponents([.hour, .minute], from: start)
        let midnight = calendar.startOfDay(for: day)
        start =
            calendar.date(
                bySettingHour: time.hour ?? 0, minute: time.minute ?? 0, second: 0, of: midnight)
            ?? midnight
    }

    /// Sixty days for the form's day list, holding both today and the chosen day.
    static func dayChoices(around chosen: Date, today: Date, calendar: Calendar) -> [Date] {
        let count = 60
        let day = calendar.startOfDay(for: chosen)
        var first = min(calendar.startOfDay(for: today), day)
        if let limit = calendar.date(byAdding: .day, value: count - 1, to: first), day > limit {
            first = calendar.date(byAdding: .day, value: -count / 2, to: day) ?? day
        }
        return (0..<count).compactMap { calendar.date(byAdding: .day, value: $0, to: first) }
    }

    /// The next half hour for today, the morning for any other day.
    static func suggestedStart(on day: Date, now: Date, calendar: Calendar) -> Date {
        let midnight = calendar.startOfDay(for: day)
        guard calendar.isDate(day, inSameDayAs: now) else {
            return calendar.date(bySettingHour: allDayAlertHour, minute: 0, second: 0, of: midnight)
                ?? midnight
        }
        let slot: TimeInterval = 30 * 60
        let elapsed = now.timeIntervalSince(midnight)
        return midnight.addingTimeInterval((elapsed / slot).rounded(.down) * slot + slot)
    }
}

/// The palette form's fields, in the order ⇥ walks them.
enum BoardFormField: CaseIterable, Hashable, Sendable {
    case title, kind, day, time, duration, calendar, alert

    static func visible(for draft: BoardDraft) -> [BoardFormField] {
        allCases.filter { $0 != .duration || (draft.kind == .event && !draft.isAllDay) }
    }
}
