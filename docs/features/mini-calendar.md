# Mini calendar

A month grid with events and reminders: the `Mini Calendar` command in the palette, and optionally a
menu bar item. It is a fork feature and works only while [Calendar](calendar.md) is on.

## Invariants

- **The menu bar item is optional.** The command needs only Calendar; the switch, off by default,
  adds the status item and its panel.
- **One read per window.** Moving inside a month queries nothing, and the dots are built once per
  read rather than per drawn cell.
- **It reads its own window.** `CalendarStore.events(in:)` fetches the drawn weeks and the listed
  days, so `MeetingSpan` keeps bounding the card, the schedule and launcher search. Per-calendar
  switches apply to both.
- **It replaces the calendar's menu bar item** while on. `Calendar in Menu Bar` still decides
  whether the item carries the next event's icon or title.
- **Reminders are asked for late.** Access is requested only from the form's button.
- **Deleting removes one occurrence**, after Tinycast's own confirmation. Nothing is edited.
- **`Model/` is Foundation-only**; `MiniCalendarTests` covers the grid, the days and the keys.

## Keys

The panel follows Itsycal:

| Key | Does |
| --- | --- |
| `h` `l` | previous, next day |
| `j` `k` | next, previous week |
| `H` `L`, `←` `→` | previous, next month |
| `J` `K`, `↓` `↑` | next, previous year |
| `⇧` with an arrow | move by day or week |
| `t`, Space | today |
| `n`, `⌘N` | new event or reminder |
| `⇥` | select the next item |
| `↵` | join or open the selected item |
| `⌫` | delete the selected item |
| `p` | keep the panel open |
| `w` | week numbers |
| `o` | open Calendar |
| `Esc` | close |

In the palette the search field keeps the letters: arrows (and the navigation bindings) move by day
and week, `⌘[` `⌘]` by month, `⇥` picks an item, `⌘N` opens the form. With a query typed, the
arrows move through the matching items. The form is its own palette screen: `⇥` walks its fields,
`⌘↵` saves and `Esc` goes back.
