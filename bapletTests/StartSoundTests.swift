//
//  StartSoundTests.swift
//  bapletTests
//

import Foundation
import Testing
@testable import Baplet

/// Tests for `StartSound.plan` and the start sound settings.
struct StartSoundTests {
    /// A fixed start time for the joined meetings.
    let start = Date(timeIntervalSince1970: 1_800_000_000)

    /// Checks that the sound waits until the start, is due from then until the grace period
    /// ends, and is dropped after that.
    @Test
    func dueAtStartWithinGrace() {
        let joined = [(key: "a", start: start)]
        #expect(StartSound.plan(joined: joined, minutesBefore: 0, now: start.addingTimeInterval(-10))
            == StartSound.Plan(next: start))
        #expect(StartSound.plan(joined: joined, minutesBefore: 0, now: start).due == ["a"])
        #expect(StartSound.plan(joined: joined, minutesBefore: 0, now: start.addingTimeInterval(StartSound.grace)).due == ["a"])
        #expect(StartSound.plan(joined: joined, minutesBefore: 0, now: start.addingTimeInterval(StartSound.grace + 1)).expired == ["a"])
    }

    /// Checks that minutes before moves the sound time earlier.
    @Test
    func minutesBeforeMovesSoundEarlier() {
        let joined = [(key: "a", start: start)]
        let threeBefore = start.addingTimeInterval(-180)
        #expect(StartSound.plan(joined: joined, minutesBefore: 3, now: threeBefore.addingTimeInterval(-1)).next == threeBefore)
        #expect(StartSound.plan(joined: joined, minutesBefore: 3, now: threeBefore).due == ["a"])
    }

    /// Checks that, with several meetings waiting, the earliest sound time is scheduled next.
    @Test
    func nextIsEarliestWaiting() {
        let later = start.addingTimeInterval(3600)
        let plan = StartSound.plan(joined: [(key: "late", start: later), (key: "soon", start: start)], minutesBefore: 0, now: start.addingTimeInterval(-60))
        #expect(plan.next == start)
        #expect(plan.due.isEmpty && plan.expired.isEmpty)
    }

    /// Checks the start sound defaults and that every start sound setting survives a reload.
    @Test
    func settingsDefaultsAndReload() {
        let name = "bapletTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!
        defer { defaults.removePersistentDomain(forName: name) }
        let missingPlist = URL(fileURLWithPath: "/nonexistent/baplet-tests.plist")

        let store = SettingsStore(defaults: defaults, sandboxContainerPlist: missingPlist)
        #expect(!store.startSoundEnabled)
        #expect(store.startSound == .glass)
        #expect(store.startSoundVolume == 1)
        #expect(store.startSoundMinutesBefore == 0)
        #expect(store.joinedMeetingKeys.isEmpty)

        store.startSoundEnabled = true
        store.startSound = .hero
        store.startSoundVolume = 0.4
        store.startSoundMinutesBefore = 2
        store.joinedMeetingKeys = ["a|1800000000"]
        let reloaded = SettingsStore(defaults: defaults, sandboxContainerPlist: missingPlist)
        #expect(reloaded.startSoundEnabled)
        #expect(reloaded.startSound == .hero)
        #expect(reloaded.startSoundVolume == 0.4)
        #expect(reloaded.startSoundMinutesBefore == 2)
        #expect(reloaded.joinedMeetingKeys == ["a|1800000000"])
    }
}
