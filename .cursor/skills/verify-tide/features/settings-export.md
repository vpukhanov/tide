# Settings and export

Settings holds the daily reminder, optional Apple Health sleep import and mood sharing, and CSV export of the journal.

## Sub-features

- `settings-open` opens Settings from the journal toolbar.
- `settings-reminder` toggles Daily Reminder and shows Reminder Time when it is on.
- `settings-health` shows Import Sleep and Share Daily Mood when Health is available.
- `settings-export` exports the journal as CSV when entries exist, and shows an empty export status otherwise.

## How to get to it (user POV)

- Choose the gear button labeled `Settings` on the journal.
- Choose `Done` to return to the journal.

## Driving it with control-tide

Preconditions:

- Opening Settings works after either launch mode.
- Export-with-data uses `control-tide launch --sample`.
- Empty export uses `control-tide launch --empty`.
- Evidence directory is `/tmp/tide-verify-evidence/$TIDE_VERIFY_RUN_ID/settings-export/`.

- **Open Settings.** Run `tap-label Settings` and `wait-label Settings`. Reminder copy `Daily Reminder` is visible.
- **Empty export.** After `--empty`, open Settings and `wait-label "No check-ins to export."` `Export Journal as CSV` is absent.
- **Sample export.** After `--sample`, open Settings. `Export Journal as CSV` is present. From and To date pickers are visible.
- **Health section.** After `--sample`, `Apple Health` is visible with `Import Sleep` and `Share Daily Mood`. Sample Health access is simulated.
- **Close.** Run `tap-label Done`. The journal header `Tide Journal` returns.
- **Proof.** Capture Settings on sample data: `settings-export/sample-settings.debug.txt` and `settings-export/sample-settings.png`.

## Gotchas

- Turning on Daily Reminder on a non-sample launch requests notification permission. `--sample` uses simulated notifications and does not prove the system permission sheet.
- Enabling Import Sleep or Share Daily Mood on a non-sample launch requests Health access. Sample mode does not prove the Health permission sheet.
- CSV export uses the system share sheet. Proving the share destination is a separate path from proving the export control is enabled.
- Sample mode stores reminder preferences in `ru.pukhanov.Tide.sample`, not the regular app preferences.
