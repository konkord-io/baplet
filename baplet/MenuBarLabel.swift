//
//  MenuBarLabel.swift
//  baplet
//

import AppKit
import EventKit
import KeyboardShortcuts
import SwiftUI

/// The always-visible menu bar item: the Baplet "b" template icon (faded while alarms are
/// paused) plus an optional countdown.
/// SwiftUI renders it as soon as the app launches (unlike the menu window, which is built
/// lazily on first click), so it also owns app startup and re-fetches events whenever the
/// calendar selection or the number of days changes, wherever that change was made.
struct MenuBarLabel: View {
    @Environment(CalendarService.self) private var calendarService
    @Environment(SettingsStore.self) private var settingsStore
    @Environment(AlarmManager.self) private var alarmManager
    @Environment(UpdateService.self) private var updateService
    @Environment(\.openWindow) private var openWindow

    /// Set once the global Today shortcut has its handler, so a repeated `.task` run (when
    /// SwiftUI recreates the label) can't register a second one that toggles the panel twice.
    private static var registeredTodayShortcut = false

    var body: some View {
        Label {
            Text("Baplet")
        } icon: {
            HStack(spacing: 2) {
                Image("BapletToolbar")
                    .opacity(alarmManager.menuBarStatus.isDimmed ? 0.4 : 1)
                if let label = alarmManager.menuBarStatus.label {
                    Text(label)
                        .monospacedDigit()
                }
            }
        }
        .task {
            await startUp()
        }
        .onChange(of: settingsStore.enabledCalendarIDs) {
            reloadEvents()
        }
        .onChange(of: settingsStore.daysToShow) {
            reloadEvents()
        }
        .onChange(of: alarmRulesSignature) {
            alarmManager.recheckNow()
        }
    }

    /// Everything that decides which events alert and what the menu bar countdown shows,
    /// so a change in Settings or a row checkbox updates the menu bar at once instead of on
    /// the next timer tick.
    private var alarmRulesSignature: [AnyHashable] {
        [
            settingsStore.workingHours.isEnabled,
            settingsStore.workingHours.startMinutes,
            settingsStore.workingHours.endMinutes,
            settingsStore.workingHours.weekdays,
            settingsStore.countdownRange,
            settingsStore.minutesBefore,
            settingsStore.alertForDeclinedMeetings,
            settingsStore.holdAlertsDuringFocus,
            settingsStore.startSoundEnabled,
            settingsStore.startSoundMinutesBefore,
            settingsStore.disabledEventAlarms,
            settingsStore.enabledOutsideHoursAlarms,
        ]
    }

    /// Runs once at launch: registers the global Today shortcut, requests calendar access if
    /// needed, loads calendars and events, and starts the alarm timer so alarms fire without
    /// the menu ever being opened.
    /// When access is granted but no calendars are selected, it opens the welcome guide on a
    /// fresh install, or Settings if the guide was already finished.
    /// Finally, also when calendar access is missing, it starts the automatic daily update
    /// check (`UpdateService.startAutomaticChecks`).
    /// Does nothing when the app only hosts unit tests (`AppEnvironment.isRunningTests`). In
    /// demo mode it hands over to `DemoMode.start` and skips all of the above, including the
    /// update check.
    private func startUp() async {
        guard !AppEnvironment.isRunningTests else { return }
        if DemoMode.isEnabled {
            DemoMode.start(calendarService: calendarService, settingsStore: settingsStore, openWindow: openWindow)
            return
        }
        defer { updateService.startAutomaticChecks(settings: settingsStore) }
        Task { await FocusStatus.shared.loadCurrent() }
        if !Self.registeredTodayShortcut {
            Self.registeredTodayShortcut = true
            KeyboardShortcuts.onKeyUp(for: .showToday) { [calendarService, settingsStore] in
                TodayPanel.toggle(calendarService: calendarService, settingsStore: settingsStore)
            }
        }

        if calendarService.authorizationStatus == .notDetermined {
            await calendarService.requestAccess()
        }
        guard calendarService.authorizationStatus == .fullAccess else { return }

        calendarService.loadCalendars()
        calendarService.fetchEvents(for: settingsStore)
        alarmManager.start(calendarService: calendarService, settingsStore: settingsStore)

        if settingsStore.enabledCalendarIDs.isEmpty {
            if settingsStore.onboardingCompleted {
                openWindow.openSettings()
            } else {
                openWindow.openWelcome()
            }
        }
    }

    /// Re-fetches the event list for the current selection and updates the menu bar status,
    /// so the menu and alarms follow a change in Settings or the welcome guide right away.
    private func reloadEvents() {
        calendarService.fetchEvents(for: settingsStore)
        alarmManager.recheckNow()
    }
}

/// Facts about the process Baplet is running in.
enum AppEnvironment {
    /// True when the app was launched as the host of a unit-test bundle, so startup work that
    /// prompts the user or registers system-wide hooks can be skipped.
    static let isRunningTests = ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil
}

/// Identifiers of Baplet's window scenes, shared by the scene definitions and the code that
/// opens or closes them.
enum WindowID {
    static let settings = "settings"
    static let welcome = "welcome"
    static let update = "update"
}

extension OpenWindowAction {
    /// How long to wait after activating the app before opening the window, so the window is
    /// created in the active app.
    private static let activationDelay: TimeInterval = 0.1

    /// Opens the Settings window and brings it to the front.
    func openSettings() {
        openInFront(id: WindowID.settings)
    }

    /// Opens the welcome guide window and brings it to the front.
    func openWelcome() {
        openInFront(id: WindowID.welcome)
    }

    /// Opens the update dialog and brings it to the front.
    func openUpdate() {
        openInFront(id: WindowID.update)
    }

    /// Opens the window scene with the given id and brings it to the front as the active
    /// window. Baplet is an agent app (no Dock icon), so it must activate itself or the window
    /// opens behind whatever app has focus. It activates before the window exists: on macOS 27
    /// a window created while the app is still inactive keeps its inactive look (grey window
    /// buttons and selection) after it gets focus, until it is clicked.
    private func openInFront(id: String) {
        NSApp.activate()
        DispatchQueue.main.asyncAfter(deadline: .now() + Self.activationDelay) {
            callAsFunction(id: id)
            for window in NSApp.windows where window.identifier?.rawValue == id {
                window.makeKeyAndOrderFront(nil)
            }
        }
    }
}
