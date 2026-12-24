import EventKit

/// The mini calendar's reads and writes. Its window is the drawn month, not `MeetingSpan`.
extension CalendarStore {
    func events(in interval: DateInterval) -> [MeetingEvent] {
        guard access == .granted else { return [] }
        let store = ensureStore()
        let selected = store.calendars(for: .event)
            .filter { !hiddenCalendarIDs.contains($0.calendarIdentifier) }
        guard !selected.isEmpty else { return [] }
        let predicate = store.predicateForEvents(
            withStart: interval.start, end: interval.end, calendars: selected)
        return store.events(matching: predicate)
            .compactMap(Self.meeting(from:))
            .filter { !$0.isDeclined }
    }

    func incompleteReminders(in interval: DateInterval) async -> [BoardReminder] {
        guard Permissions.remindersAccess() == .granted else { return [] }
        let store = ensureStore()
        let predicate = store.predicateForIncompleteReminders(
            withDueDateStarting: interval.start, ending: interval.end, calendars: nil)
        return await withCheckedContinuation { continuation in
            // EventKit answers on its own queue, so the closure must not inherit the main actor.
            store.fetchReminders(matching: predicate) { @Sendable found in
                continuation.resume(returning: (found ?? []).compactMap(Self.boardReminder(from:)))
            }
        }
    }

    /// The calendars, or reminder lists, a new item may be written to.
    func writableCalendars(for kind: BoardDraft.Kind) -> [MeetingCalendar] {
        guard access(for: kind) == .granted else { return [] }
        return ensureStore().calendars(for: kind == .event ? .event : .reminder)
            .filter(\.allowsContentModifications)
            .map {
                MeetingCalendar(
                    id: $0.calendarIdentifier, title: $0.title, accountName: $0.source.title)
            }
            .sorted { $0.title.localizedCaseInsensitiveCompare($1.title) == .orderedAscending }
    }

    func access(for kind: BoardDraft.Kind) -> CalendarAccess {
        kind == .event ? Permissions.calendarAccess() : Permissions.remindersAccess()
    }

    func requestRemindersAccess() async -> Bool {
        let granted = await Permissions.requestRemindersAccess()
        if granted { rebuildStore() }
        return granted
    }

    func add(_ draft: BoardDraft, calendar: Calendar) -> Bool {
        guard access(for: draft.kind) == .granted else { return false }
        let store = ensureStore()
        let chosen = draft.calendarID.flatMap { store.calendar(withIdentifier: $0) }
        do {
            switch draft.kind {
            case .event:
                guard let target = chosen ?? store.defaultCalendarForNewEvents else { return false }
                let event = EKEvent(eventStore: store)
                event.calendar = target
                event.title = draft.trimmedTitle
                event.isAllDay = draft.isAllDay
                let start = draft.isAllDay ? calendar.startOfDay(for: draft.start) : draft.start
                event.startDate = start
                event.endDate = draft.isAllDay ? start : draft.end
                if let offset = draft.alarmOffset { event.addAlarm(EKAlarm(relativeOffset: offset)) }
                try store.save(event, span: .thisEvent, commit: true)
            case .reminder:
                guard let target = chosen ?? store.defaultCalendarForNewReminders() else { return false }
                let reminder = EKReminder(eventStore: store)
                reminder.calendar = target
                reminder.title = draft.trimmedTitle
                let fields: Set<Calendar.Component> =
                    draft.isAllDay ? [.year, .month, .day] : [.year, .month, .day, .hour, .minute]
                reminder.dueDateComponents = calendar.dateComponents(fields, from: draft.start)
                if let offset = draft.alarmOffset {
                    let base = draft.isAllDay ? calendar.startOfDay(for: draft.start) : draft.start
                    reminder.addAlarm(EKAlarm(absoluteDate: base.addingTimeInterval(offset)))
                }
                try store.save(reminder, commit: true)
            }
        } catch {
            return false
        }
        reload()
        return true
    }

    /// Removes this occurrence only; the rest of a series stays.
    func delete(_ meeting: MeetingEvent) -> Bool {
        let store = ensureStore()
        guard let target = store.calendar(withIdentifier: meeting.calendarID) else { return false }
        // Padded, or a zero-length event would fall outside its own window.
        let predicate = store.predicateForEvents(
            withStart: meeting.start, end: meeting.end.addingTimeInterval(1), calendars: [target])
        let match = store.events(matching: predicate).first { event in
            event.startDate.map { Self.occurrenceID(of: event, start: $0) } == meeting.id
        }
        guard let match, (try? store.remove(match, span: .thisEvent, commit: true)) != nil else {
            return false
        }
        reload()
        return true
    }

    func complete(_ reminder: BoardReminder) -> Bool {
        let store = ensureStore()
        guard let item = store.calendarItem(withIdentifier: reminder.id) as? EKReminder else {
            return false
        }
        item.isCompleted = true
        guard (try? store.save(item, commit: true)) != nil else { return false }
        reload()
        return true
    }

    func delete(_ reminder: BoardReminder) -> Bool {
        let store = ensureStore()
        guard let item = store.calendarItem(withIdentifier: reminder.id) as? EKReminder,
            (try? store.remove(item, commit: true)) != nil
        else { return false }
        reload()
        return true
    }

    nonisolated private static func boardReminder(from reminder: EKReminder) -> BoardReminder? {
        guard let components = reminder.dueDateComponents,
            let due = (components.calendar ?? .current).date(from: components)
        else { return nil }
        var color: MeetingEvent.CalendarColor?
        if let space = CGColorSpace(name: CGColorSpace.sRGB),
            let values = reminder.calendar?.cgColor?.converted(
                to: space, intent: .defaultIntent, options: nil)?.components,
            values.count >= 3
        {
            color = MeetingEvent.CalendarColor(red: values[0], green: values[1], blue: values[2])
        }
        return BoardReminder(
            id: reminder.calendarItemIdentifier, title: reminder.title ?? "", due: due,
            hasTime: components.hour != nil, color: color)
    }
}
