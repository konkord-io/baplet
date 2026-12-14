# Baplet

A macOS menu bar app that keeps you on top of your calendar events with customizable alarm alerts.

<p align="center">
  <img src="design/baplet.svg" width="128" height="128" alt="Baplet logo">
</p>

**[⬇ Download Baplet for macOS](https://github.com/konkord-io/baplet/releases/latest/download/Baplet.dmg)** (macOS 26.3+, free) · or `brew install konkord-io/tap/baplet` · [website](https://baplet.konkord.io) · [docs](https://baplet.konkord.io/docs) · [all releases](https://github.com/konkord-io/baplet/releases)

Baplet is free. If it helps you, [sponsor it on GitHub](https://github.com/sponsors/lazee): it helps pay Apple's yearly developer fee, so Baplet can one day open without the Open Anyway step.

> Baplet isn't signed by Apple, so macOS blocks it the first time you open it. After dragging it to Applications, open **System Settings → Privacy & Security** and click **Open Anyway** next to Baplet (or run `xattr -dr com.apple.quarantine /Applications/Baplet.app`). You only do this once: later versions install from inside Baplet via **Settings → About → Check for Updates**.

## Features

- **Menu bar integration** — see upcoming events at a glance, with a countdown to your next meeting today (e.g. `1h34m`, how early it appears is configurable); pick an event with the arrow keys, Return to join
- **Working hours** — only alert during the hours and days you work; meetings outside them stay quiet unless you switch them on one by one
- **Declined meetings stay quiet** — meetings you declined, and cancelled meetings still in your calendar, don't alert (struck through in the list; switch one on with its checkbox, or turn declined alerts back on in Settings → Alerts)
- **Focus aware** — optionally hold back alerts while a Focus such as Do Not Disturb is on (add Baplet's Focus filter to that Focus); they show when it ends if the meeting is still going
- **Today panel** — a global shortcut shows what's left of today from any app, with the same keys
- **Multiple calendar support** — select which calendars to monitor from all connected sources
- **Customizable alert styles** — choose between four visual styles:
  - Popup Dialog
  - Glassmorphic (frosted glass card)
  - Bold & Minimal (large typography, no card)
  - Warm & Playful (gradient card with hero image)
- **Overlap warning** — an alert lists other meetings at the same time; join one and the others wait until it ends
- **Start sound** — optionally a second sound when a meeting you joined from the alert starts, with its own sound and volume
- **Smart snooze** — snooze alerts for 1, 3, 5, 10, 15, 20, or 30 minutes
- **Meeting link detection** — automatically detects Google Meet, Zoom, Teams, Webex, GoTo Meeting, and Slack Huddle links
- **Open in Calendar** — jump straight to the event in Apple Calendar
- **Configurable lead time** — set how many minutes before an event to trigger the alarm

## Screenshots

*Coming soon*

## Requirements

- macOS 26.3+
- Xcode 26.6 (to build; CI uses the same version)
- Calendar access permission

## Building

From the repo root, run `make` for a menu of developer tasks (run, run with logs, test, build, stop, clean, open in Xcode), or call one directly, e.g. `make run` or `make test`.

Or in Xcode:

1. Open `baplet.xcodeproj` in Xcode
2. Select the `baplet` scheme
3. Build and run (Cmd+R)

On first launch the app will request calendar access. Grant full access for all features to work.

## Releasing

Every pull request and push to `main` that changes code is built and tested by GitHub Actions (`.github/workflows/ci.yml`). Changes to docs or the website skip it. Releases are made by pushing a version tag (`.github/workflows/release.yml`).

### Make a release

1. Make sure `main` is green (the CI check on the last merge passed) and pull it locally.
2. Pick the version, using [semantic versioning](https://semver.org): `1.2.3` → `1.2.4` for fixes, `1.3.0` for new features.
3. Tag and push:
   ```sh
   git tag v1.3.0 && git push origin v1.3.0
   ```
4. In about a minute, CI has:
   - run the tests
   - built `Baplet-1.3.0.dmg`. The tag sets the app version, and the GitHub run number becomes the build number.
   - created a **draft** release with the DMG and install notes. It's not public yet.
5. Open **GitHub → Releases** and check the draft: download and try the DMG, and replace the **What's new** placeholder with the changes (Baplet's update window shows these notes to users). Then click **Publish release**.

To build the same DMG locally without releasing: `make dmg VERSION=1.3.0`.

### Fixing a mistake

If the build failed or the draft is wrong, delete the draft and the tag, fix `main`, and tag again:

```sh
gh release delete v1.3.0 --yes
git push origin --delete v1.3.0 && git tag -d v1.3.0
```

Once a release is published, don't reuse its version: ship the fix as the next patch version instead.

### Installing a release (for the people you share it with)

1. Open the DMG and drag **Baplet** to **Applications**.
2. Start Baplet. macOS blocks it the first time, because Baplet isn't signed by Apple.
3. Open **System Settings → Privacy & Security**, scroll down, click **Open Anyway** next to Baplet and confirm. As an alternative, run once:
   ```sh
   xattr -dr com.apple.quarantine /Applications/Baplet.app
   ```
4. Allow calendar access when Baplet asks.

With Homebrew instead of the DMG (Homebrew 7 asks you to trust the tap first; the Open Anyway step above still applies):

```sh
brew trust konkord-io/tap
brew install konkord-io/tap/baplet
```

The cask lives in [konkord-io/homebrew-tap](https://github.com/konkord-io/homebrew-tap). Publishing a release runs `.github/workflows/homebrew.yml`, which updates its version and SHA-256 using the `HOMEBREW_TAP_TOKEN` secret (a fine-grained token with Contents read and write on the tap). Baplet updates itself, so the cask is marked `auto_updates` and `brew upgrade` leaves it alone.

After that, Baplet keeps itself up to date: it checks GitHub daily (or via **Settings → About → Check for Updates**), shows **Update available** in the menu, and **Install & Restart** downloads the new DMG, verifies its SHA-256 against the checksum GitHub publishes, swaps the app and relaunches, with no Open Anyway step. A version downloaded by hand from the website still needs Open Anyway.

### Signing

Baplet is free software, so it isn't signed with a paid Apple Developer ID. Release builds are signed with Baplet's own self-signed certificate ("Baplet Release Signing") instead:

|                                    |                                                                 |
| ---------------------------------- | --------------------------------------------------------------- |
| First launch                       | "Open Anyway" in Privacy & Security once (macOS can't verify a self-signed developer) |
| Calendar permission after updates  | Kept, because every release is signed with the same certificate |
| Updates                            | In-app (Check for Updates), no Open Anyway                      |

`release.yml` imports the certificate from the repository secrets `MACOS_SIGNING_P12_BASE64` and `MACOS_SIGNING_P12_PASSWORD` and refuses to release without them. `make dmg` signs with it when `SIGN_IDENTITY` is set and checks the result; without it, the DMG is ad-hoc signed for local tries. The certificate must never be replaced: a new one makes macOS ask every user for calendar access again. Its SHA-1 fingerprint is `476a66de31db738a85b5e21719b82752ca256184`; anyone can check a copy with `codesign --verify --deep --strict /Applications/Baplet.app` and `codesign -d -r- /Applications/Baplet.app` (it must show `certificate root = H"476a66de…"`), as the docs page's "Verify your download" section explains.

## License

Baplet is released under the [MIT License](LICENSE). © 2026 Jakob Vad Nielsen.
