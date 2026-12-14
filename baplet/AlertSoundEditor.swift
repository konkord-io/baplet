//
//  AlertSoundEditor.swift
//  baplet
//

import SwiftUI

/// Form rows for alert sound: the on/off switch, then (while on) the sound picker with a play
/// button and the volume slider. Picking a sound plays it once. Shared by Settings → Alerts
/// and the welcome guide, so both edit the same settings the same way.
struct AlertSoundEditor: View {
    @Environment(SettingsStore.self) private var settingsStore

    /// Lays out the switch, and while sound is on the picker, play button and volume slider.
    var body: some View {
        @Bindable var settings = settingsStore

        Toggle("Play sound on alert", isOn: $settings.soundEnabled)
        if settingsStore.soundEnabled {
            SoundChoiceRows(sound: $settings.alertSound, volume: $settings.alertVolume)
        }
    }
}

/// Form rows for the start sound of joined meetings: the on/off switch, then (while on) how
/// many minutes before the start it plays, and its own sound and volume. Picking a sound
/// plays it once.
struct StartSoundEditor: View {
    @Environment(SettingsStore.self) private var settingsStore

    /// Lays out the switch, and while on the timing stepper, sound picker and volume slider.
    var body: some View {
        @Bindable var settings = settingsStore

        Toggle("Sound when a joined meeting starts", isOn: $settings.startSoundEnabled)
        if settingsStore.startSoundEnabled {
            LabeledContent("Play") {
                HStack(spacing: 6) {
                    Text(timingText)
                        .monospacedDigit()
                    Stepper("", value: $settings.startSoundMinutesBefore, in: StartSound.minutesBeforeRange)
                        .labelsHidden()
                }
            }
            SoundChoiceRows(sound: $settings.startSound, volume: $settings.startSoundVolume)
                .onChange(of: settingsStore.startSound) {
                    AlertSoundPlayer.play(settingsStore.startSound, volume: settingsStore.startSoundVolume)
                }
        }
    }

    /// "At the start" or "N min before", for the stepper.
    private var timingText: String {
        let minutes = settingsStore.startSoundMinutesBefore
        return minutes == 0 ? "At the start" : "\(minutes) min before"
    }
}

/// A sound picker with a play button and a volume slider, bound to one sound setting and its
/// volume. Releasing the slider plays the sound at the new volume.
struct SoundChoiceRows: View {
    @Binding var sound: AlertSound
    @Binding var volume: Double

    /// Lays out the picker with its play button, then the volume slider.
    var body: some View {
        LabeledContent("Sound") {
            HStack(spacing: 8) {
                Picker("Sound", selection: $sound) {
                    ForEach(AlertSound.allCases) { sound in
                        Text(sound.label).tag(sound)
                    }
                }
                .labelsHidden()
                .fixedSize()
                Button {
                    AlertSoundPlayer.play(sound, volume: volume)
                } label: {
                    Image(systemName: "play.fill")
                }
                .help("Play sound")
                .accessibilityLabel("Play sound")
            }
        }
        LabeledContent("Volume") {
            HStack(spacing: 8) {
                Image(systemName: "speaker.fill")
                    .foregroundStyle(.secondary)
                Slider(value: $volume, in: 0.1...1) { editing in
                    if !editing { AlertSoundPlayer.play(sound, volume: volume) }
                }
                .frame(width: 160)
                Image(systemName: "speaker.wave.3.fill")
                    .foregroundStyle(.secondary)
            }
        }
    }
}

/// Plays the newly picked sound once, so the user hears what they chose. Attached where the
/// editor is shown rather than inside it, since `onChange` belongs on a view, not on rows.
struct PlaysPickedAlertSound: ViewModifier {
    @Environment(SettingsStore.self) private var settingsStore

    /// Watches the chosen sound and plays it whenever it changes.
    func body(content: Content) -> some View {
        content.onChange(of: settingsStore.alertSound) {
            AlertSoundPlayer.play(settings: settingsStore)
        }
    }
}

extension View {
    /// Plays the alert sound whenever the user picks a different one.
    func playsPickedAlertSound() -> some View {
        modifier(PlaysPickedAlertSound())
    }
}
