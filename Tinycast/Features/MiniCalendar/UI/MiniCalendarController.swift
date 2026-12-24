import AppKit
import Carbon.HIToolbox
import Observation
import SwiftUI

/// Owns the mini calendar: its menu bar item, its panel and every action taken from either.
@MainActor
final class MiniCalendarController: NSObject, NSWindowDelegate {
    let model: MiniCalendarModel
    private unowned let core: AppCore

    private var statusItem: NSStatusItem?
    private var panel: MiniCalendarPanel?
    /// The click that took key from the panel also reaches the item, which must not reopen it.
    private var closedByFocusAt = Date.distantPast
    /// A permission prompt takes key, and the form behind it has to survive that.
    private var isAskingForAccess = false
    private var observation = 0

    init(core: AppCore) {
        self.core = core
        model = MiniCalendarModel(store: core.calendarStore, settings: core.settings)
    }

    /// The palette's calendar needs only Calendar itself.
    var isAvailable: Bool { core.settings.calendarEnabled }
    /// The menu bar item is a switch of its own on top of that.
    var isActive: Bool { isAvailable && core.settings.miniCalendarEnabled }

    var calendarCoordinator: CalendarCoordinator { core.calendarCoordinator }

    // MARK: - Feature switch

    func apply() {
        core.appIndex.setCommandsVisible([.miniCalendar], isAvailable)
        let isShowing =
            core.paletteCoordinator.isShowing(.calendarBoard)
            || core.paletteCoordinator.isShowing(.calendarItemEditor)
        if !isAvailable, isShowing { core.paletteCoordinator.hidePalette() }
        guard isActive else {
            remove()
            return
        }
        if statusItem == nil { install() }
        observeStatusItem()
    }

    private func install() {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        item.autosaveName = "\(Bundle.main.bundleIdentifier ?? "Tinycast").miniCalendar"
        item.button?.target = self
        item.button?.action = #selector(toggle)
        item.button?.sendAction(on: [.leftMouseDown, .rightMouseDown])
        statusItem = item
    }

    private func remove() {
        observation += 1
        closePanel()
        panel = nil
        if let statusItem { NSStatusBar.system.removeStatusItem(statusItem) }
        statusItem = nil
    }

    // MARK: - Menu bar item

    /// One live observation at a time; `apply` starting another retires the last.
    private func observeStatusItem() {
        observation += 1
        let current = observation
        withObservationTracking {
            renderStatusItem()
        } onChange: { [weak self] in
            Task { @MainActor in
                guard let self, current == self.observation else { return }
                self.observeStatusItem()
            }
        }
    }

    private func renderStatusItem() {
        guard let button = statusItem?.button else { return }
        let now = core.meetingClock.now
        let meeting = core.calendarCoordinator.menuBarEvent
        let appName = Bundle.main.appDisplayName
        var image = Self.dayImage(Calendar.current.component(.day, from: now))
        var title = ""
        switch core.settings.calendarMenuBarDisplay {
        case .disabled: break
        case .meetingIcon:
            if let symbol = meeting?.link?.provider.sfSymbol,
                let provider = NSImage(systemSymbolName: symbol, accessibilityDescription: nil)
            {
                image = provider
            }
        case .meetingTitle:
            if let meeting {
                let countdown = UpcomingWindow.menuBarCountdown(for: meeting, now: now, locale: .current)
                title = " \(MenuBarSummary.title(meeting.title)) • \(countdown)"
            }
        }
        button.image = image
        button.title = title
        button.imagePosition = title.isEmpty ? .imageOnly : .imageLeading
        button.setAccessibilityLabel(title.isEmpty ? appName : "\(appName): \(title)")
    }

    /// A page with the date on it, drawn as a template so the menu bar inks it.
    nonisolated private static func dayImage(_ day: Int) -> NSImage {
        let image = NSImage(size: NSSize(width: 18, height: 16), flipped: false) { rect in
            let page = NSBezierPath(roundedRect: rect.insetBy(dx: 1, dy: 1), xRadius: 3, yRadius: 3)
            page.lineWidth = 1.2
            NSColor.black.setStroke()
            page.stroke()
            let text = String(day) as NSString
            let attributes: [NSAttributedString.Key: Any] = [
                .font: NSFont.monospacedDigitSystemFont(ofSize: 9.5, weight: .semibold),
                .foregroundColor: NSColor.black
            ]
            let size = text.size(withAttributes: attributes)
            text.draw(
                at: NSPoint(x: rect.midX - size.width / 2, y: rect.midY - size.height / 2),
                withAttributes: attributes)
            return true
        }
        image.isTemplate = true
        return image
    }

    @objc private func toggle() {
        if panel?.isVisible == true {
            closePanel()
        } else if Date().timeIntervalSince(closedByFocusAt) > 0.3 {
            showPanel()
        }
    }

    // MARK: - Panel

    func showPanel(editing: Bool = false) {
        guard isActive else { return }
        let panel = ensurePanel()
        if !panel.isVisible {
            // A form left in the palette is not this panel's to show.
            model.endEditing()
            model.reopen()
        }
        if editing { model.beginEditing() }
        place(panel)
        panel.makeKeyAndOrderFront(nil)
        panel.orderFrontRegardless()
    }

    func closePanel() {
        guard let panel, panel.isVisible else { return }
        panel.orderOut(nil)
        model.endEditing()
    }

    private func ensurePanel() -> MiniCalendarPanel {
        if let panel { return panel }
        let hosting = NSHostingView(
            rootView: MiniCalendarPanelView(controller: self).paletteEnvironment(core))
        hosting.setFrameSize(hosting.fittingSize)
        // From here the view reports its own size, and `resize` keeps it under the menu bar.
        hosting.sizingOptions = []
        let panel = MiniCalendarPanel(content: hosting)
        panel.delegate = self
        panel.onKey = { [weak self] event in self?.handle(event) ?? false }
        self.panel = panel
        return panel
    }

    private func place(_ panel: NSPanel) {
        let anchor = statusItem?.button?.window
        guard let screen = anchor?.screen ?? NSScreen.main else { return }
        let visible = screen.visibleFrame
        let size = panel.frame.size
        let midX = anchor?.frame.midX ?? visible.maxX
        let top = min(anchor?.frame.minY ?? visible.maxY, visible.maxY) - Theme.Spacing.xs
        let left = max(
            visible.minX + Theme.Spacing.xs,
            min(midX - size.width / 2, visible.maxX - size.width - Theme.Spacing.xs))
        panel.setFrameOrigin(NSPoint(x: left, y: top - size.height))
    }

    func resize(to size: CGSize) {
        guard let panel, size.width > 0, size.height > 0, panel.frame.size != size else { return }
        panel.setContentSize(size)
        place(panel)
        panel.invalidateShadow()
    }

    func windowDidResignKey(_ notification: Notification) {
        guard !model.isPinned, !core.isShowingDialog, !isAskingForAccess else { return }
        closedByFocusAt = Date()
        closePanel()
    }

    // MARK: - Keys

    private func handle(_ event: NSEvent) -> Bool {
        let flags = event.modifierFlags.intersection([.command, .shift, .control, .option])
        let special = Self.special(for: Int(event.keyCode))
        if model.draft != nil {
            // The form's fields own every key but the two that leave it.
            if (panel?.firstResponder as? NSTextView)?.hasMarkedText() == true { return false }
            if special == .escape, flags.isEmpty {
                model.endEditing()
                return true
            }
            if special == .returnKey, flags == .command {
                save()
                return true
            }
            return false
        }
        let character =
            ASCIIKeyboardLayout.character(for: event)?.lowercased()
            ?? event.charactersIgnoringModifiers?.lowercased()
        guard
            let command = BoardKey.resolve(
                character: character, special: special, shift: flags.contains(.shift),
                command: flags.contains(.command), control: flags.contains(.control),
                option: flags.contains(.option))
        else { return false }
        perform(command)
        return true
    }

    private static func special(for keyCode: Int) -> BoardKey.Special? {
        switch keyCode {
        case kVK_LeftArrow: .left
        case kVK_RightArrow: .right
        case kVK_UpArrow: .up
        case kVK_DownArrow: .down
        case kVK_Return, kVK_ANSI_KeypadEnter: .returnKey
        case kVK_Delete, kVK_ForwardDelete: .delete
        case kVK_Escape: .escape
        case kVK_Tab: .tab
        case kVK_Space: .space
        default: nil
        }
    }

    func perform(_ command: BoardCommand) {
        switch command {
        case .days(let count): model.move(days: count)
        case .months(let count): model.move(months: count)
        case .today: model.goToToday()
        case .newItem: model.beginEditing()
        case .activate:
            guard let item = model.selectedItem ?? model.listed.first else {
                model.beginEditing()
                return
            }
            activate(item)
        case .delete:
            if let item = model.selectedItem { delete(item) }
        case .togglePin: model.isPinned.toggle()
        case .openCalendarApp: openCalendarApp()
        case .toggleWeekNumbers: core.settings.miniCalendarShowsWeekNumbers.toggle()
        case .selectNext: model.selectItem(step: 1)
        case .selectPrevious: model.selectItem(step: -1)
        case .close: closePanel()
        }
    }

    // MARK: - Actions

    /// Joins an event's call or opens it where it lives.
    func activate(_ item: BoardItem) {
        dismissUnlessPinned()
        switch item.source {
        case .event(let meeting): core.calendarCoordinator.join(meeting)
        case .reminder: openRemindersApp()
        }
    }

    func openInCalendar(_ meeting: MeetingEvent) {
        dismissUnlessPinned()
        core.calendarCoordinator.openInCalendar(meeting)
    }

    func copyLink(_ meeting: MeetingEvent) {
        dismissUnlessPinned()
        core.calendarCoordinator.copyLink(meeting)
    }

    func openCalendarApp() {
        dismissUnlessPinned()
        core.paletteCoordinator.hidePalette(restoreFocus: false)
        let webcal = URL(string: "webcal://").flatMap { NSWorkspace.shared.urlForApplication(toOpen: $0) }
        open(webcal, or: "com.apple.iCal")
    }

    func openRemindersApp() {
        core.paletteCoordinator.hidePalette(restoreFocus: false)
        open(nil, or: "com.apple.reminders")
    }

    private func open(_ application: URL?, or bundleID: String) {
        let workspace = NSWorkspace.shared
        guard let url = application ?? workspace.urlForApplication(withBundleIdentifier: bundleID)
        else { return }
        workspace.openApplication(at: url, configuration: NSWorkspace.OpenConfiguration())
    }

    func showSettings() {
        closePanel()
        core.settingsCoordinator.showSettings(tab: .calendar)
    }

    private func dismissUnlessPinned() {
        if !model.isPinned { closePanel() }
    }

    func complete(_ reminder: BoardReminder) {
        guard core.calendarStore.complete(reminder) else {
            core.showMessage(String(localized: "Couldn't update the reminder"), tone: .danger)
            return
        }
        model.refresh()
    }

    func delete(_ item: BoardItem) {
        let message =
            item.meeting == nil ? nil : String(localized: "If it repeats, only this one is deleted.")
        Task {
            let confirmed = await core.confirm(
                title: String(localized: "Delete “\(item.title)”?"), message: message,
                symbol: "trash", confirmTitle: String(localized: "Delete"))
            if panel?.isVisible == true { panel?.makeKey() }
            guard confirmed else { return }
            let deleted =
                switch item.source {
                case .event(let meeting): core.calendarStore.delete(meeting)
                case .reminder(let reminder): core.calendarStore.delete(reminder)
                }
            guard deleted else {
                core.showMessage(String(localized: "Couldn't delete it"), tone: .danger)
                return
            }
            model.refresh()
        }
    }

    // MARK: - The form

    func save() {
        guard let draft = model.draft, draft.isValid else { return }
        guard core.calendarStore.add(draft, calendar: model.calendar) else {
            model.saveFailed = true
            return
        }
        model.endEditing()
        model.select(draft.start)
    }

    func allowReminders() {
        guard core.calendarStore.access(for: .reminder) == .notDetermined else {
            closePanel()
            Permissions.openRemindersSettings()
            return
        }
        isAskingForAccess = true
        NSApp.activate()
        Task {
            _ = await core.calendarStore.requestRemindersAccess()
            isAskingForAccess = false
            if panel?.isVisible == true { panel?.makeKey() }
            model.reloadWritable()
            model.refresh()
        }
    }

    // MARK: - Palette

    func showInPalette() {
        guard isAvailable else {
            core.showMessage(String(localized: "Turn Calendar on in Settings first"), tone: .neutral)
            return
        }
        closePanel()
        model.reopen()
        core.paletteCoordinator.togglePalette(mode: .calendarBoard)
    }

    func newItemFromPalette() {
        closePanel()
        model.beginEditing()
        core.paletteCoordinator.showPalette(mode: .calendarItemEditor)
    }

    func saveFromPalette() {
        guard let draft = model.draft, draft.isValid, !core.isShowingDialog else { return }
        save()
        // A form still open means the write failed, and it says so itself.
        guard model.draft == nil else { return }
        leavePaletteForm()
        core.showMessage(
            draft.kind == .event
                ? String(localized: "Event created") : String(localized: "Reminder created"))
    }

    func cancelPaletteForm() {
        model.endEditing()
        leavePaletteForm()
    }

    private func leavePaletteForm() {
        guard core.palette.mode == .calendarItemEditor else { return }
        if !core.palette.pop(preservingSelection: true) {
            core.paletteCoordinator.hidePalette()
            core.palette.prepare(mode: .launcher)
        }
    }
}
