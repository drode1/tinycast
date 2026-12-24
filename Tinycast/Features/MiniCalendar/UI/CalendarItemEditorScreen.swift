import SwiftUI

/// The new event or reminder form inside the palette.
struct CalendarItemEditorScreen: PaletteScreen {
    let controller: MiniCalendarController
    let openMenuCorner: MenuPanelCorner?
    let openInputMenu: (PopoverMenuContent, MenuPanelCorner, Int) -> Void

    private var model: MiniCalendarModel { controller.model }

    var rows: [MeetingEvent] { [] }
    var primaryActionTitle: String {
        model.draft?.kind == .reminder
            ? String(localized: "Create Reminder") : String(localized: "Create Event")
    }
    let hidesSearchField = true
    let actsWithoutRows = true

    func hasPrimaryAction(at selection: Int) -> Bool { model.draft != nil }
    func isPrimaryActionEnabled(at selection: Int) -> Bool { model.draft?.isValid == true }
    func hasActions(at selection: Int) -> Bool { false }
    func ownsVerticalKeys(at selection: Int) -> Bool { true }

    func tab(at selection: Int, backwards: Bool) -> Bool {
        model.advanceFormFocus(backwards: backwards)
        return true
    }

    func activate(at selection: Int) { controller.saveFromPalette() }
    func secondary(at selection: Int) -> Bool { false }

    func body(selection: Int, scroll: ScrollIntent) -> AnyView {
        AnyView(
            CalendarItemEditorView(
                controller: controller, openMenuCorner: openMenuCorner, openInputMenu: openInputMenu))
    }
}

private struct CalendarItemEditorView: View {
    let controller: MiniCalendarController
    let openMenuCorner: MenuPanelCorner?
    let openInputMenu: (PopoverMenuContent, MenuPanelCorner, Int) -> Void

    @Environment(PaletteState.self) private var palette
    @Environment(\.metrics) private var metrics
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var focusedField: BoardFormField?
    @FocusState private var focusedControl: BoardFormField?
    @State private var menuFrames: [BoardFormField: CGRect] = [:]

    private var model: MiniCalendarModel { controller.model }

    var body: some View {
        ScrollView {
            if let draft = model.draft {
                form(draft)
            }
        }
        .scrollClipDisabled()
        .edgeDissolve()
        .focusEffectDisabled()
        .task(id: palette.focusToken) {
            palette.noteEditingField(true)
            await Task.yield()
            guard !Task.isCancelled else { return }
            focusedField = model.formField
        }
        .onChange(of: model.formField) { _, field in focusedField = field }
        .onChange(of: focusedField) { _, field in
            if let field { model.formField = field }
            focusedControl = field == .title ? nil : field
        }
        .onChange(of: focusedControl) { _, field in
            if let field { focusedField = field }
        }
        .onChange(of: model.draft?.kind) { model.reloadWritable() }
        .onDisappear { palette.noteEditingField(false) }
    }

    private func form(_ draft: BoardDraft) -> some View {
        VStack(spacing: metrics.spacing.xl) {
            FormRow("Title") {
                FormTextInput(
                    text: title, focused: titleFocused, placeholder: String(localized: "Title"),
                    label: String(localized: "Title"), moveFocus: model.advanceFormFocus
                )
                .frame(height: metrics.size.dialogButtonHeight)
                .formFieldChrome(focused: focusedField == .title)
            }
            choice(
                "Type", field: .kind, current: draft.kind, values: BoardDraft.Kind.allCases,
                label: { $0 == .event ? String(localized: "Event") : String(localized: "Reminder") },
                pick: { model.draft?.kind = $0 })
            timeRows(draft)
            targetRows(draft)
        }
        .font(metrics.typography.rowTitle)
        .foregroundStyle(Theme.Colors.textPrimary)
        .padding(.horizontal, metrics.spacing.xxxl * 2)
        .padding(.vertical, metrics.spacing.md)
    }

    @ViewBuilder
    private func timeRows(_ draft: BoardDraft) -> some View {
        let calendar = model.calendar
        let day = calendar.startOfDay(for: draft.start)
        choice(
            "Date", field: .day, current: day,
            values: BoardDraft.dayChoices(around: day, today: Date(), calendar: calendar),
            label: label(day:),
            pick: { model.draft?.setDay($0, calendar: calendar) })
        choice(
            "Time", field: .time, current: draft.minuteOfDay(in: calendar),
            values: BoardDraft.timeChoices,
            label: { label(time: $0, on: day) },
            pick: { model.draft?.setTime($0, calendar: calendar) })
        if draft.kind == .event, !draft.isAllDay {
            choice(
                "Duration", field: .duration, current: draft.durationMinutes,
                values: BoardDraft.durations,
                label: { EventDraft.label(duration: $0, locale: .current) },
                pick: { model.draft?.durationMinutes = $0 })
        }
    }

    @ViewBuilder
    private func targetRows(_ draft: BoardDraft) -> some View {
        choice(
            "Calendar", field: .calendar, current: draft.calendarID,
            values: [String?.none] + model.writable.map { Optional($0.id) },
            label: label(calendarID:),
            pick: { model.draft?.calendarID = $0 })
        choice(
            "Alert", field: .alert, current: draft.alert, values: BoardAlert.allCases,
            label: \.title,
            pick: { model.draft?.alert = $0 })
        if draft.kind == .reminder, model.writable.isEmpty {
            FormRow {
                Button("Allow Reminders Access…") { controller.allowReminders() }
            }
        }
        if model.saveFailed {
            FormRow {
                Text("Couldn't save it. Check the calendar and its access.")
                    .font(metrics.typography.rowTrailing)
                    .foregroundStyle(.red)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var title: Binding<String> {
        Binding(get: { model.draft?.title ?? "" }, set: { model.draft?.title = $0 })
    }

    private var titleFocused: Binding<Bool> {
        Binding(
            get: { focusedField == .title },
            set: { value in
                if value { focusedField = .title } else if focusedField == .title { focusedField = nil }
            })
    }

    private func label(day: Date) -> String {
        let calendar = model.calendar
        if calendar.isDateInToday(day) { return String(localized: "Today") }
        if calendar.isDateInTomorrow(day) { return String(localized: "Tomorrow") }
        return day.formatted(calendar.formatStyle.weekday(.abbreviated).month(.abbreviated).day())
    }

    private func label(time minutes: Int?, on day: Date) -> String {
        guard let minutes,
            let date = model.calendar.date(
                bySettingHour: minutes / 60, minute: minutes % 60, second: 0, of: day)
        else { return String(localized: "All day") }
        return MeetingTimeFormat.clock(date)
    }

    private func label(calendarID: String?) -> String {
        guard let found = model.writable.first(where: { $0.id == calendarID }) else {
            return String(localized: "Default")
        }
        return "\(found.title) · \(found.accountName)"
    }

    private func choice<Value: Equatable>(
        _ name: LocalizedStringResource, field: BoardFormField, current: Value, values: [Value],
        label: @escaping (Value) -> String, pick: @escaping (Value) -> Void
    ) -> some View {
        let frame = menuFrames[field] ?? .zero
        let isOpen = openMenuCorner == .belowControl(frame)
        let open = {
            let items = values.map { value in
                PopoverMenuItem(title: label(value), icon: .blank) { pick(value) }
            }
            openInputMenu(
                PopoverMenuContent(items: items), .belowControl(frame),
                values.firstIndex(of: current) ?? 0)
        }
        return FormRow(name) {
            HStack {
                Text(label(current))
                Spacer()
                Image(systemName: "chevron.down")
                    .font(metrics.typography.disclosure)
                    .foregroundStyle(Theme.Colors.textSecondary)
                    .rotationEffect(.degrees(isOpen ? 180 : 0))
                    .animation(reduceMotion ? nil : Theme.MenuMotion.chevronAnimation, value: isOpen)
            }
            .frame(maxWidth: .infinity)
            .padding(.horizontal, metrics.spacing.xl)
            .frame(height: metrics.size.dialogButtonHeight)
            .contentShape(.rect)
            .onTapGesture(perform: open)
            .focusable()
            .focused($focusedControl, equals: field)
            .onKeyPress(keys: [.return, .space, .downArrow]) { press in
                // ⌘↵ saves the form, so it is not this control's.
                guard !press.modifiers.contains(.command) else { return .ignored }
                open()
                return .handled
            }
            .onGeometryChange(for: CGRect.self) {
                $0.frame(in: .global)
            } action: {
                menuFrames[field] = $0
            }
            .formFieldChrome(focused: focusedField == field)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(name))
            .accessibilityValue(label(current))
            .accessibilityAddTraits(.isButton)
            .accessibilityAction { open() }
        }
    }
}
