import Foundation
import Observation

/// The selected day, what falls around it and the open form; panel and palette read one.
@MainActor
@Observable
final class MiniCalendarModel {
    private(set) var selected = Calendar.current.startOfDay(for: Date())
    private(set) var events: [MeetingEvent] = []
    private(set) var reminders: [BoardReminder] = []
    /// Derived once per change, since the views ask for them on every draw.
    private(set) var items: [BoardItem] = []
    private(set) var days: [BoardDay] = []
    /// The listed items in order, once each, though an item may span several listed days.
    private(set) var listed: [BoardItem] = []
    private(set) var dots: [Date: [MeetingEvent.CalendarColor?]] = [:]
    private(set) var writable: [MeetingCalendar] = []
    var selectedItemID: String?
    /// The form's draft while it is open.
    var draft: BoardDraft?
    var saveFailed = false
    var isPinned = false
    var formField = BoardFormField.title

    private let store: CalendarStore
    private let settings: AppSettings
    /// Reminders answer later, so only the newest request may land.
    @ObservationIgnored private var generation = 0
    /// The window already read, so moving inside a month queries nothing.
    @ObservationIgnored private var loaded: DateInterval?
    /// A grid depends only on its month, so moving inside one reuses it.
    @ObservationIgnored private var gridCache: (calendar: Calendar, rows: Int, grid: MonthGrid)?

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
        // Read before the cache answers, so a view still observes all three.
        let (day, rows, calendar) = (selected, settings.miniCalendarRows, calendar)
        if let cache = gridCache, cache.rows == rows, cache.calendar == calendar,
            calendar.isDate(day, equalTo: cache.grid.month, toGranularity: .month)
        {
            return cache.grid
        }
        let grid = MonthGrid(containing: day, rows: rows, calendar: calendar)
        gridCache = (calendar, rows, grid)
        return grid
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

    /// Reads again, for when the store or a setting that shapes the window changed.
    func refresh() {
        loaded = nil
        load()
    }

    private func load() {
        let window = window
        guard window != loaded else {
            list()
            return
        }
        loaded = window
        events = store.events(in: window)
        draw()
        generation += 1
        let request = generation
        Task {
            let found = await store.incompleteReminders(in: window)
            guard request == generation, found != reminders else { return }
            reminders = found
            draw()
        }
    }

    private func draw() {
        items =
            events.map { BoardItem(source: .event($0)) }
            + reminders.map { BoardItem(source: .reminder($0)) }
        dots = BoardAgenda.dots(across: grid.days, items: items, calendar: calendar)
        list()
    }

    private func list() {
        days = BoardAgenda.days(from: selected, count: listDays, items: items, calendar: calendar)
        var seen = Set<String>()
        listed = days.flatMap(\.items).filter { seen.insert($0.id).inserted }
    }

    // MARK: - Moving

    func select(_ day: Date) {
        selected = calendar.startOfDay(for: day)
        selectedItemID = nil
        load()
    }

    func goToToday() { select(Date()) }

    /// Today, read afresh: what a surface shows as it opens.
    func reopen() {
        loaded = nil
        goToToday()
    }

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
        formField = .title
        draft = BoardDraft(
            start: BoardDraft.suggestedStart(on: selected, now: Date(), calendar: calendar))
        reloadWritable()
    }

    func endEditing() {
        draft = nil
        saveFailed = false
    }

    func advanceFormFocus(backwards: Bool) {
        guard let draft else { return }
        let fields = BoardFormField.visible(for: draft)
        let index = fields.firstIndex(of: formField) ?? 0
        formField = fields[(index + (backwards ? fields.count - 1 : 1)) % fields.count]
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
