//
//  StartSound.swift
//  baplet
//

import Foundation

/// Decides when the start sound plays for meetings the user joined from an alert: at the
/// meeting's start, or a chosen number of minutes before. Pure, so the timing can be tested.
enum StartSound {
    /// How long after its time a start sound may still play, for example when the Mac was busy
    /// or asleep. Later than this it is dropped, since the meeting is well under way.
    static let grace: TimeInterval = 120

    /// Range of minutes before the start the sound can be set to play. Capped at 5 so it never
    /// comes before the default five-minute alert the user joined from.
    static let minutesBeforeRange = 0...5

    /// What to do with the joined meetings right now.
    struct Plan: Equatable {
        /// Keys whose sound should play now.
        var due: [String] = []
        /// Keys whose sound time passed more than `grace` ago; they are forgotten silently.
        var expired: [String] = []
        /// When the next sound is due, to schedule a timer; nil when none is waiting.
        var next: Date?
    }

    /// Sorts the joined meetings (key and start) into due, expired and waiting, given how many
    /// minutes before the start the sound plays. A meeting is due from its sound time until
    /// `grace` after it.
    static func plan(joined: [(key: String, start: Date)], minutesBefore: Int, now: Date) -> Plan {
        var plan = Plan()
        for meeting in joined {
            let soundTime = meeting.start.addingTimeInterval(-Double(minutesBefore) * 60)
            if now < soundTime {
                plan.next = min(plan.next ?? soundTime, soundTime)
            } else if now.timeIntervalSince(soundTime) <= grace {
                plan.due.append(meeting.key)
            } else {
                plan.expired.append(meeting.key)
            }
        }
        return plan
    }
}
