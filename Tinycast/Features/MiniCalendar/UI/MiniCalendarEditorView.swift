import SwiftUI

/// The panel's form for a new event or reminder.
struct MiniCalendarEditorView: View {
    let controller: MiniCalendarController
    @Binding var draft: BoardDraft

    @Environment(\.metrics) private var metrics
    @FocusState private var titleFocused: Bool

    private var model: MiniCalendarModel { controller.model }

    var body: some View {
        VStack(alignment: .leading, spacing: metrics.spacing.md) {
            Picker("Kind", selection: $draft.kind) {
                Text("Event").tag(BoardDraft.Kind.event)
                Text("Reminder").tag(BoardDraft.Kind.reminder)
            }
            .pickerStyle(.segmented)
            .labelsHidden()

            TextField("Title", text: $draft.title)
                .textFieldStyle(.roundedBorder)
                .focused($titleFocused)
                .onSubmit { controller.save() }

            Toggle("All day", isOn: $draft.isAllDay)

            DatePicker(
                "Date", selection: $draft.start,
                displayedComponents: draft.isAllDay ? [.date] : [.date, .hourAndMinute]
            )
            .datePickerStyle(.field)

            if draft.kind == .event, !draft.isAllDay {
                Picker("Duration", selection: $draft.durationMinutes) {
                    ForEach(BoardDraft.durations, id: \.self) { minutes in
                        Text(EventDraft.label(duration: minutes, locale: .current)).tag(minutes)
                    }
                }
            }

            Picker("Calendar", selection: $draft.calendarID) {
                Text("Default").tag(String?.none)
                ForEach(model.writable) { calendar in
                    Text(verbatim: "\(calendar.title) · \(calendar.accountName)")
                        .tag(Optional(calendar.id))
                }
            }

            Picker("Alert", selection: $draft.alert) {
                ForEach(BoardAlert.allCases) { alert in
                    Text(alert.title).tag(alert)
                }
            }

            if draft.kind == .reminder, model.writable.isEmpty {
                Button("Allow Reminders Access…") { controller.allowReminders() }
            }
            if model.saveFailed {
                Text("Couldn't save it. Check the calendar and its access.")
                    .foregroundStyle(.red)
                    .fixedSize(horizontal: false, vertical: true)
            }

            HStack {
                Button("Cancel") { model.endEditing() }
                Spacer()
                Button("Add") { controller.save() }
                    .buttonStyle(.borderedProminent)
                    .disabled(!draft.isValid)
            }
        }
        .font(metrics.typography.rowTrailing)
        .onAppear { titleFocused = true }
        .onChange(of: draft.kind) { model.reloadWritable() }
    }
}

extension BoardAlert {
    var title: String {
        switch self {
        case .none: String(localized: "None")
        case .atStart: String(localized: "At the start")
        case .fiveMinutes: String(localized: "5 minutes before")
        case .tenMinutes: String(localized: "10 minutes before")
        case .fifteenMinutes: String(localized: "15 minutes before")
        case .thirtyMinutes: String(localized: "30 minutes before")
        case .oneHour: String(localized: "1 hour before")
        case .oneDay: String(localized: "1 day before")
        }
    }
}
