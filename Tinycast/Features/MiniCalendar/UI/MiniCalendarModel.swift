import Foundation
import Observation

/// What the mini calendar shows: the selected day, what falls around it, and the open form.
/// The panel and the palette screen read one model, so both stand on the same day.
@MainActor
@Observable
final class MiniCalendarModel {
    private(set) var selected = Calendar.current.startOfDay(for: Date())
    private(set) var events: [MeetingEvent] = []
    private(set) var reminders: [BoardReminder] = []
    private(set) var writable: [MeetingCalendar] = []
    var selectedItemID: String?
    /// The form's draft while it is open.
    var draft: BoardDraft?
    var saveFailed = false
    var isPinned = false

    private let store: CalendarStore
    private let settings: AppSettings
    /// Reminders answer later, so only the newest request may land.
    @ObservationIgnored private var generation = 0

    init(store: CalendarStore, settings: AppSettings) {
        self.store = store
        self.settings = settings
    }

    var calendar: Calendar {
        var calendar = Calendar.current
        calendar.firstWeekday = min(max(settings.miniCalendarFirstWeekday, 1), 7)
        return calendar
    }

    var grid: MonthGrid {
        MonthGrid(containing: selected, rows: settings.miniCalendarRows, calendar: calendar)
    }

    var items: [BoardItem] {
        events.map { BoardItem(source: .event($0)) }
            + reminders.map { BoardItem(source: .reminder($0)) }
    }

    var days: [BoardDay] {
        BoardAgenda.days(from: selected, count: listDays, items: items, calendar: calendar)
    }

    /// The listed items in order, once each, though an item may span several listed days.
    var listed: [BoardItem] {
        var seen = Set<String>()
        return days.flatMap(\.items).filter { seen.insert($0.id).inserted }
    }

    var selectedItem: BoardItem? { listed.first { $0.id == selectedItemID } }

    private var listDays: Int { min(max(settings.miniCalendarListDays, 1), 14) }

    /// The drawn weeks, stretched to cover the listed days past the last one.
    private var window: DateInterval {
        let grid = grid
        let listEnd = calendar.date(byAdding: .day, value: listDays, to: selected) ?? selected
        return DateInterval(
            start: min(grid.interval.start, selected), end: max(grid.interval.end, listEnd))
    }

    func refresh() {
        let window = window
        events = store.events(in: window)
        generation += 1
        let request = generation
        Task {
            let found = await store.incompleteReminders(in: window)
            guard request == generation, found != reminders else { return }
            reminders = found
        }
    }

    // MARK: - Moving

    func select(_ day: Date) {
        selected = calendar.startOfDay(for: day)
        selectedItemID = nil
        refresh()
    }

    func goToToday() { select(Date()) }

    func move(days: Int) {
        guard let day = calendar.date(byAdding: .day, value: days, to: selected) else { return }
        select(day)
    }

    func move(months: Int) {
        guard let day = calendar.date(byAdding: .month, value: months, to: selected) else { return }
        select(day)
    }

    func selectItem(step: Int) {
        let listed = listed
        guard !listed.isEmpty else { return }
        guard let index = listed.firstIndex(where: { $0.id == selectedItemID }) else {
            selectedItemID = (step > 0 ? listed.first : listed.last)?.id
            return
        }
        selectedItemID = listed[(index + step + listed.count) % listed.count].id
    }

    // MARK: - The form

    func beginEditing() {
        saveFailed = false
        draft = BoardDraft(
            start: BoardDraft.suggestedStart(on: selected, now: Date(), calendar: calendar))
        reloadWritable()
    }

    func endEditing() {
        draft = nil
        saveFailed = false
    }

    /// The calendars for the draft's kind; a choice made for the other kind is dropped.
    func reloadWritable() {
        guard let draft else { return }
        writable = store.writableCalendars(for: draft.kind)
        if let chosen = draft.calendarID, !writable.contains(where: { $0.id == chosen }) {
            self.draft?.calendarID = nil
        }
    }
}
