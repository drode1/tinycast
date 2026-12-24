/// What a key press asks of the mini calendar.
enum BoardCommand: Equatable, Sendable {
    case days(Int)
    case months(Int)
    case today
    case newItem
    case activate
    case delete
    case togglePin
    case openCalendarApp
    case toggleWeekNumbers
    case selectNext
    case selectPrevious
    case close
}

/// The panel's keys, following Itsycal's: h j k l move by day and week, H L by month.
enum BoardKey {
    enum Special: Sendable {
        case left, right, up, down, returnKey, delete, escape, tab, space
    }

    /// `character` is the key's lowercased letter through the ASCII-capable layout.
    static func resolve(
        character: String?, special: Special?, shift: Bool, command: Bool, control: Bool, option: Bool
    ) -> BoardCommand? {
        guard !control, !option else { return nil }
        if command {
            if special == .delete { return .delete }
            switch character {
            case "n": return .newItem
            case "o": return .openCalendarApp
            default: return nil
            }
        }
        if let special { return resolve(special, shift: shift) }
        switch character {
        case "h": return shift ? .months(-1) : .days(-1)
        case "l": return shift ? .months(1) : .days(1)
        case "j": return shift ? .months(12) : .days(7)
        case "k": return shift ? .months(-12) : .days(-7)
        case "t": return .today
        case "n": return .newItem
        case "p": return .togglePin
        case "o": return .openCalendarApp
        case "w": return .toggleWeekNumbers
        default: return nil
        }
    }

    private static func paged(_ shift: Bool, days: Int, months: Int) -> BoardCommand {
        if shift { .days(days) } else { .months(months) }
    }

    /// Bare arrows page the month and year; with Shift they move the selected day.
    private static func resolve(_ special: Special, shift: Bool) -> BoardCommand {
        switch special {
        case .left: paged(shift, days: -1, months: -1)
        case .right: paged(shift, days: 1, months: 1)
        case .up: paged(shift, days: -7, months: -12)
        case .down: paged(shift, days: 7, months: 12)
        case .returnKey: .activate
        case .delete: .delete
        case .escape: .close
        case .tab: if shift { .selectPrevious } else { .selectNext }
        case .space: .today
        }
    }
}
