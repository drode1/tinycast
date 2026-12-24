import Foundation
import Testing

@testable import Tinycast

struct MiniCalendarTests {
    static var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Europe/Moscow") ?? .gmt
        calendar.firstWeekday = 2
        return calendar
    }

    static func date(_ year: Int, _ month: Int, _ day: Int, _ hour: Int = 0, _ minute: Int = 0) -> Date {
        let components = DateComponents(year: year, month: month, day: day, hour: hour, minute: minute)
        return calendar.date(from: components) ?? Date(timeIntervalSinceReferenceDate: 0)
    }

    static func event(
        _ title: String, _ start: Date, _ end: Date, allDay: Bool = false, red: Double = 0
    ) -> BoardItem {
        BoardItem(
            source: .event(
                MeetingEvent(
                    id: title, title: title, start: start, end: end, isAllDay: allDay, isDeclined: false,
                    calendarID: "c", calendarName: "Calendar",
                    calendarColor: MeetingEvent.CalendarColor(red: red, green: 0, blue: 0),
                    calendarItemID: title, link: nil)))
    }

    // MARK: Month grid

    @Test func theGridStartsWithTheWeekHoldingTheFirst() {
        let grid = MonthGrid(containing: Self.date(2026, 12, 24), rows: 7, calendar: Self.calendar)
        #expect(grid.days.count == 49)
        #expect(grid.days.first == Self.date(2026, 11, 30))
        #expect(grid.month == Self.date(2026, 12, 1))
        #expect(grid.monthIndices == 1...31)
        #expect(grid.interval.end == Self.date(2027, 1, 18))
    }

    @Test(arguments: [(3, 42), (6, 42), (8, 56), (20, 56)])
    func theRowCountStaysWithinBounds(_ rows: Int, _ count: Int) {
        let grid = MonthGrid(containing: Self.date(2026, 12, 1), rows: rows, calendar: Self.calendar)
        #expect(grid.days.count == count)
    }

    @Test func theOutlineStepsAroundThePartialWeeks() {
        let grid = MonthGrid(containing: Self.date(2026, 12, 1), rows: 6, calendar: Self.calendar)
        let expected = [
            (1, 0), (7, 0), (7, 4), (4, 4), (4, 5), (0, 5), (0, 1), (1, 1)
        ].map { MonthGrid.Corner(column: $0.0, row: $0.1) }
        #expect(grid.outline == expected)
    }

    @Test func aMonthOfWholeWeeksOutlinesAsARectangle() {
        // February 2027 runs Monday the 1st to Sunday the 28th.
        let grid = MonthGrid(containing: Self.date(2027, 2, 10), rows: 6, calendar: Self.calendar)
        #expect(grid.monthIndices == 0...27)
        #expect(Set(grid.outline.map(\.row)) == [0, 1, 3, 4])
        #expect(Set(grid.outline.map(\.column)) == [0, 7])
    }

    // MARK: Days

    @Test func anEventSpanningMidnightShowsOnBothDays() {
        let event = Self.event("Night", Self.date(2026, 12, 24, 23), Self.date(2026, 12, 25, 1))
        #expect(BoardAgenda.occurs(event, on: Self.date(2026, 12, 24), calendar: Self.calendar))
        #expect(BoardAgenda.occurs(event, on: Self.date(2026, 12, 25), calendar: Self.calendar))
        #expect(!BoardAgenda.occurs(event, on: Self.date(2026, 12, 26), calendar: Self.calendar))
    }

    @Test func anEventEndingAtMidnightStaysOnItsOwnDay() {
        let event = Self.event("Late", Self.date(2026, 12, 24, 22), Self.date(2026, 12, 25))
        #expect(!BoardAgenda.occurs(event, on: Self.date(2026, 12, 25), calendar: Self.calendar))
    }

    @Test func allDayItemsLeadTheDay() {
        let items = [
            Self.event("Walk", Self.date(2026, 12, 24, 9), Self.date(2026, 12, 24, 10)),
            Self.event(
                "Holiday", Self.date(2026, 12, 24), Self.date(2026, 12, 24, 23, 59), allDay: true)
        ]
        let titles = BoardAgenda.items(on: Self.date(2026, 12, 24), from: items, calendar: Self.calendar)
            .map(\.title)
        #expect(titles == ["Holiday", "Walk"])
    }

    @Test func oneDotPerColourAndAtMostThree() {
        let start = Self.date(2026, 12, 24, 9)
        let end = Self.date(2026, 12, 24, 10)
        let items = [0.1, 0.1, 0.2, 0.3, 0.4].enumerated().map { index, red in
            Self.event("e\(index)", start, end, red: red)
        }
        let dots = BoardAgenda.dots(across: [start], items: items, calendar: Self.calendar)[start] ?? []
        #expect(dots.map { $0?.red } == [0.1, 0.2, 0.3])
    }

    @Test func dotsFollowAnItemAcrossItsDaysOnly() {
        let days = (23...27).map { Self.date(2026, 12, $0) }
        let trip = Self.event("Trip", Self.date(2026, 12, 24, 22), Self.date(2026, 12, 26))
        let dots = BoardAgenda.dots(across: days, items: [trip], calendar: Self.calendar)
        #expect(dots.keys.sorted() == [days[1], days[2]])
    }

    @Test func aChosenTimeAndDayKeepEachOther() {
        var draft = BoardDraft(start: Self.date(2026, 12, 24, 9))
        draft.setTime(18 * 60 + 30, calendar: Self.calendar)
        draft.setDay(Self.date(2026, 12, 30), calendar: Self.calendar)
        #expect(draft.start == Self.date(2026, 12, 30, 18, 30))
        draft.setTime(nil, calendar: Self.calendar)
        #expect(draft.isAllDay && draft.minuteOfDay(in: Self.calendar) == nil)
        #expect(!BoardFormField.visible(for: draft).contains(.duration))
    }

    @Test(arguments: [(2026, 12, 24), (2027, 6, 1), (2025, 1, 1)])
    func theDayListHoldsTheChosenDay(_ year: Int, _ month: Int, _ day: Int) {
        let chosen = Self.date(year, month, day)
        let days = BoardDraft.dayChoices(
            around: chosen, today: Self.date(2026, 12, 24, 12), calendar: Self.calendar)
        #expect(days.count == 60)
        #expect(days.contains(chosen))
    }

    @Test func theSelectedDayIsListedEvenWhenEmpty() {
        let later = Self.event("Later", Self.date(2026, 12, 26, 9), Self.date(2026, 12, 26, 10))
        let days = BoardAgenda.days(
            from: Self.date(2026, 12, 24, 15), count: 4, items: [later], calendar: Self.calendar)
        #expect(days.map(\.date) == [Self.date(2026, 12, 24), Self.date(2026, 12, 26)])
    }

    // MARK: Draft

    @Test func todaySuggestsTheNextHalfHour() {
        let now = Self.date(2026, 12, 24, 9, 42)
        let start = BoardDraft.suggestedStart(on: now, now: now, calendar: Self.calendar)
        #expect(start == Self.date(2026, 12, 24, 10))
    }

    @Test func anotherDaySuggestsTheMorning() {
        let start = BoardDraft.suggestedStart(
            on: Self.date(2026, 12, 30), now: Self.date(2026, 12, 24, 22), calendar: Self.calendar)
        #expect(start == Self.date(2026, 12, 30, 9))
    }

    @Test(arguments: [
        (BoardAlert.none, false, TimeInterval?.none), (.atStart, false, 0), (.tenMinutes, false, -600),
        (.atStart, true, 32400), (.oneDay, true, -54000)
    ])
    func theAlarmCountsFromTheStart(_ alert: BoardAlert, _ allDay: Bool, _ offset: TimeInterval?) {
        var draft = BoardDraft(start: Self.date(2026, 12, 24, 9))
        draft.alert = alert
        draft.isAllDay = allDay
        #expect(draft.alarmOffset == offset)
    }

    @Test func aBlankTitleIsNotWritten() {
        var draft = BoardDraft(start: Self.date(2026, 12, 24, 9))
        draft.title = "  "
        #expect(!draft.isValid)
    }

    // MARK: Keys

    @Test(arguments: [
        ("h", false, BoardCommand.days(-1)), ("l", false, .days(1)), ("j", false, .days(7)),
        ("k", false, .days(-7)), ("h", true, .months(-1)), ("l", true, .months(1)),
        ("t", false, .today), ("n", false, .newItem), ("p", false, .togglePin)
    ])
    func lettersMoveAsInItsycal(_ character: String, _ shift: Bool, _ command: BoardCommand) {
        let resolved = BoardKey.resolve(
            character: character, special: nil, shift: shift, command: false, control: false,
            option: false)
        #expect(resolved == command)
    }

    @Test func arrowsPageTheMonthAndShiftMovesTheDay() {
        let bare = BoardKey.resolve(
            character: nil, special: .left, shift: false, command: false, control: false, option: false)
        let shifted = BoardKey.resolve(
            character: nil, special: .left, shift: true, command: false, control: false, option: false)
        #expect(bare == .months(-1))
        #expect(shifted == .days(-1))
    }

    @Test func unknownChordsAreLeftAlone() {
        let resolved = BoardKey.resolve(
            character: ",", special: nil, shift: false, command: true, control: false, option: false)
        #expect(resolved == nil)
    }
}
