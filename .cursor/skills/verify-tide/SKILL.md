---
name: verify-tide
description: Drive the Tide iPhone journal on an isolated iOS Simulator, exercise a mapped user feature through XCUITest, and capture screenshot plus accessibility evidence. Use when verifying Tide UI behavior, check-in save/cancel, journal history, trends, settings, or medications.
---

# Verify Tide

Tide is a daily check-in journal for iPhone (`ru.pukhanov.Tide`). The primary surface is the SwiftUI app on iOS Simulator. Secondary surfaces are the Home Screen widget, Shortcuts/Siri intents, `tidevibed://check-in`, and the static landing pages in `Landing/`. This skill drives the iPhone app. `./scripts/test.sh` is the hosted unit and intent suite; it is not a substitute for a user-path proof.

Read [features/README.md](features/README.md) before driving, then follow the matching feature file.

## Launch

Use a fresh run id and an empty simulator. Do not boot or drive the developer's `iPhone 17` or any already-booted device.

```sh
export TIDE_VERIFY_RUN_ID=my-run
.cursor/skills/verify-tide/scripts/control-tide launch --empty
```

`--empty` uninstalls Tide on the run simulator, reinstalls the Debug build, and launches with no arguments. SwiftData creates the journal on first open. The empty journal is usable when the button `first-check-in` (`Start my first check-in`) and the header `Tide Journal` exist.

For seeded journal, trends, insights, and history journeys:

```sh
.cursor/skills/verify-tide/scripts/control-tide launch --sample
```

`--sample` passes the Debug launch argument `--sample-check-ins`. That mode uses an in-memory store, the `ru.pukhanov.Tide.sample` preferences suite, simulated notifications and Apple Health, and disables widget publishing. The sample journal already contains today's check-in, so `today-check-in` is present and labeled `Edit today’s check-in`.

Launch builds with:

```sh
xcodebuild -project Tide.xcodeproj -scheme Tide \
  -destination "platform=iOS Simulator,id=$UDID" \
  -configuration Debug \
  -derivedDataPath /tmp/tide-verify-$TIDE_VERIFY_RUN_ID/derived-app \
  build
```

The helper creates simulator `Tide Verify $TIDE_VERIFY_RUN_ID` as iPhone 17 on iOS 27.3, matching `README.md`. There is no login. CloudKit is configured, but an empty local store still opens on Simulator.

Ready means the UI wait above succeeded, not merely that `simctl launch` printed a pid. Launch writes `launch-simctl.txt`, `launch-ready.log`, `launch-journal.debug.txt`, and `launch-journal.png` under `/tmp/tide-verify-evidence/$TIDE_VERIFY_RUN_ID`.

Two verification runs can sit side by side because each run owns a uniquely named simulator. Never pass `booted` to `simctl`. Never drive a simulator this run did not create.

Teardown is `control-tide cleanup`.

## Doctor

```sh
.cursor/skills/verify-tide/scripts/control-tide doctor
```

Doctor is read-only. It requires the run state file, a Booted simulator with that run's UDID, Tide installed and running, and the baseline control for the launch mode (`first-check-in` after `--empty`, `today-check-in` after `--sample`). It prints the bundle version from the built app. Run doctor after launch and whenever a drive looks wrong. After a journey mutates the empty journal, `first-check-in` is gone; relaunch `--empty` before expecting that baseline again.

## Drive

Drive with `control-tide ui`. Prefer accessibility identifiers from this repo over labels, and labels over coordinates.

```sh
.cursor/skills/verify-tide/scripts/control-tide ui --script /tmp/tide-verify-$TIDE_VERIFY_RUN_ID/journey.drive
```

Or pipe the script on stdin. Each line is one command:

| Command | Meaning |
| --- | --- |
| `wait-id first-check-in 20` | Wait for an accessibility identifier |
| `wait-label "Tide Journal" 10` | Wait for an accessibility label |
| `tap-id today-check-in` | Tap by identifier |
| `tap-label Settings` | Tap by label |
| `type-id medication-name-0 Magnesium` | Focus an identifier and type |
| `exists-id check-in-save` | Assert presence |
| `missing-id check-in-cancel` | Assert absence |
| `selected-id metric-mood-4` | Assert the selected trait |
| `enabled-id check-in-save` / `disabled-id check-in-save` | Assert enabled state |
| `swipe-up` / `swipe-down` | Scroll the app |
| `snapshot /tmp/tide-verify-evidence/$TIDE_VERIFY_RUN_ID/step.debug.txt` | Write the XCUI hierarchy |
| `screenshot /tmp/tide-verify-evidence/$TIDE_VERIFY_RUN_ID/step.png` | Write a PNG from the UI test |

Stable handles:

- `first-check-in` — empty journal CTA
- `today-check-in` — Today summary; label `Check in today` or `Edit today’s check-in`
- `check-in-cancel`, `check-in-save` — editor toolbar
- `sleep-manual`, `sleep-apply` — sleep duration
- `metric-mood-4`, `metric-energy-2`, `metric-irritability-1`, `metric-restedness-3` — rating stops; values are 1-based
- `medication-edit-list`, `medication-add`, `medication-name-0`, `medication-amount-0`, `medication-unit-0`, `medication-done`, `medication-cancel`
- `trend-metrics`, `history-month`
- Labels: `Tide Journal`, `Settings`, `Done`, `Start my first check-in`, `Mood, Pleasant`

Deep link, after launch:

```sh
.cursor/skills/verify-tide/scripts/control-tide openurl tidevibed://check-in
```

The existing XCUI harness in the app repo is `TideIntentTests`, which launches with `--sample-check-ins` and taps `today-check-in`, `check-in-cancel`, and `metric-mood-*`. Use that suite for intent regressions. Use `control-tide` for mapped user journeys.

## Evidence

Write every proof artifact under `/tmp/tide-verify-evidence/$TIDE_VERIFY_RUN_ID/`. Cleanup deletes the simulator and `/tmp/tide-verify-$TIDE_VERIFY_RUN_ID`, and leaves that evidence directory in place.

A proof must:

- Use the real user path: launch the installed app, tap the same controls a person taps, save through `check-in-save`. Do not call `CheckInStore` or other internal setters.
- Capture the action and the resulting state: screenshot and hierarchy before the tap, after the editor opens, and after save or cancel.
- Verify side effects on a second user-facing view: Today summary, history row, or reopened editor. Sample mode is in-memory, so relaunching the sample app restores the seed; empty mode persists in the simulator app container until cleanup deletes the simulator.
- Keep mocks at production boundaries that already exist. `--sample-check-ins` is the Debug sample boundary for Health, notifications, and widget publishing. Do not invent extra fakes.
- Treat `--sample` as a seeded fixture, not a dry-run. Observe what it actually does: it skips the on-disk journal, uses sample preferences, and does not publish widget state. Confirm those skips from launch arguments and the resulting UI, not from the scheme name alone.

Record the feature id and entry point in artifact filenames, for example `daily-check-in/after-save.png`.

## Cleanup

```sh
.cursor/skills/verify-tide/scripts/control-tide cleanup
```

Cleanup terminates `ru.pukhanov.Tide` only on this run's UDID, then shuts down and deletes the simulator this run created. It never kills processes by name (`Simulator`, `Tide`, `launchd_sim`). It never deletes another run's simulator or the developer's devices. Scratch under `/tmp/tide-verify-$TIDE_VERIFY_RUN_ID` is removed. Evidence under `/tmp/tide-verify-evidence/$TIDE_VERIFY_RUN_ID` stays.

If launch fails, still run cleanup for that `TIDE_VERIFY_RUN_ID` before retrying.

## Helpers

`control-tide` is executable. Invoke it from the repo root:

```sh
.cursor/skills/verify-tide/scripts/control-tide launch --empty
.cursor/skills/verify-tide/scripts/control-tide doctor
.cursor/skills/verify-tide/scripts/control-tide ui --script journey.drive
.cursor/skills/verify-tide/scripts/control-tide screenshot --path /tmp/tide-verify-evidence/$TIDE_VERIFY_RUN_ID/journal.png
.cursor/skills/verify-tide/scripts/control-tide snapshot --path /tmp/tide-verify-evidence/$TIDE_VERIFY_RUN_ID/journal.debug.txt
.cursor/skills/verify-tide/scripts/control-tide openurl tidevibed://check-in
.cursor/skills/verify-tide/scripts/control-tide cleanup
```

The UI driver lives in `.cursor/skills/verify-tide/harness/TideVerify.xcodeproj` and is invoked only through `control-tide ui`.
