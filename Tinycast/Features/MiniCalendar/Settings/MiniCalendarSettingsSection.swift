import SwiftUI

struct MiniCalendarSettingsSection: View {
    @Environment(AppSettings.self) private var settings

    var body: some View {
        @Bindable var settings = settings
        Section {
            Toggle(isOn: $settings.miniCalendarEnabled) {
                SettingsRowTitle(.calendarMiniCalendar, "Mini calendar in the menu bar")
                Text("Reads every event in the months you view. Nothing leaves this Mac.")
            }
            Group {
                Picker(selection: $settings.miniCalendarFirstWeekday) {
                    ForEach([1, 2, 7], id: \.self) { weekday in
                        Text(verbatim: Calendar.current.standaloneWeekdaySymbols[weekday - 1]).tag(weekday)
                    }
                } label: {
                    SettingsRowTitle(.calendarMiniCalendar, "First day of week")
                }
                Picker(selection: $settings.miniCalendarRows) {
                    ForEach(Array(MonthGrid.rowRange), id: \.self) { rows in
                        Text(verbatim: "\(rows)").tag(rows)
                    }
                } label: {
                    SettingsRowTitle(.calendarMiniCalendar, "Weeks shown")
                }
                Picker(selection: $settings.miniCalendarListDays) {
                    Text("1 day").tag(1)
                    Text("2 days").tag(2)
                    Text("3 days").tag(3)
                    Text("7 days").tag(7)
                } label: {
                    SettingsRowTitle(.calendarMiniCalendar, "Event list shows")
                }
                Toggle(isOn: $settings.miniCalendarShowsWeekNumbers) {
                    SettingsRowTitle(.calendarMiniCalendar, "Show week numbers")
                }
                .toggleStyle(.checkbox)
                LabeledContent {
                    WeekdayPicker(mask: $settings.miniCalendarHighlightedDays)
                } label: {
                    SettingsRowTitle(.calendarMiniCalendar, "Shaded days")
                }
            }
            .settingsEnabled(settings.miniCalendarEnabled)
        } header: {
            SettingsSectionHeader(.calendarMiniCalendar)
        }
    }
}

/// One toggle per weekday, in the grid's own order.
private struct WeekdayPicker: View {
    @Binding var mask: Int
    @Environment(AppSettings.self) private var settings

    var body: some View {
        let symbols = Calendar.current.veryShortStandaloneWeekdaySymbols
        let names = Calendar.current.standaloneWeekdaySymbols
        HStack(spacing: Theme.Spacing.xs) {
            ForEach(0..<symbols.count, id: \.self) { column in
                let weekday = (settings.miniCalendarFirstWeekday - 1 + column + symbols.count) % symbols.count
                Toggle(isOn: binding(weekday)) {
                    Text(verbatim: symbols[weekday])
                }
                .toggleStyle(.button)
                .accessibilityLabel(Text(verbatim: names[weekday]))
            }
        }
    }

    private func binding(_ weekday: Int) -> Binding<Bool> {
        Binding(
            get: { mask & (1 << weekday) != 0 },
            set: { mask = $0 ? mask | (1 << weekday) : mask & ~(1 << weekday) })
    }
}
