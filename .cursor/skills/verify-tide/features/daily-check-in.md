# Daily check-in

Daily check-in lets a person open today's editor, answer any of the five questions, save or cancel, and later edit the saved values from the journal.

## Sub-features

- `check-in-open-empty` opens the editor from `Start my first check-in` on an empty journal.
- `check-in-open-today` opens the editor from Today when no entry exists, or edits today's saved entry.
- `check-in-rate` selects and clears mood, energy, irritability, and restedness.
- `check-in-sleep` sets or clears sleep duration.
- `check-in-save` persists at least one answer.
- `check-in-cancel` discards an unfinished draft.
- `check-in-deeplink` opens today's editor from `tidevibed://check-in`.

## How to get to it (user POV)

- On an empty journal, choose `Start my first check-in`.
- On a journal that already has history, choose `Check In` on Today, or tap today's saved summary to edit.
- Open `tidevibed://check-in`, the Home Screen widget, a reminder, or the Open Daily Check-In shortcut.

## Driving it with control-tide

Preconditions:

- Tide was launched with `control-tide launch --empty`.
- `control-tide doctor` reports mode `empty` and `first-check-in`.
- Evidence directory is `/tmp/tide-verify-evidence/$TIDE_VERIFY_RUN_ID/daily-check-in/`.

- **Open editor.** Choose `Start my first check-in`. Run `tap-id first-check-in`. The editor shows `check-in-cancel`, `check-in-save`, `sleep-manual`, and `metric-mood-4`. `check-in-save` is disabled.
- **Rate mood.** Choose Pleasant. Run `tap-id metric-mood-4` and `selected-id metric-mood-4`. `check-in-save` becomes enabled.
- **Save.** Choose the save checkmark. Run `tap-id check-in-save`. The editor closes. Today shows `today-check-in` with accessibility label `Edit today’s check-in` and value containing `Mood: Pleasant`.
- **Confirm persistence.** Reopen today's entry. Run `tap-id today-check-in` and `selected-id metric-mood-4`. Cancel back to the journal with `tap-id check-in-cancel`.
- **Cancel draft.** Open the editor again, change mood to Neutral (`metric-mood-3`), and cancel. Run `tap-id today-check-in`, `tap-id metric-mood-3`, `tap-id check-in-cancel`. Reopening still shows `metric-mood-4` selected.
- **Deep link.** From the journal, run `control-tide openurl tidevibed://check-in`, then `wait-id check-in-cancel`. The editor opens for today.
- **Proof.** Capture the saved journal. Run `snapshot` and `screenshot` to `daily-check-in/after-save.debug.txt` and `daily-check-in/after-save.png`. Both artifacts identify Tide and Pleasant.

Sample-mode edit path, when the journey starts from `launch --sample`:

- Today already has a saved check-in. Run `tap-id today-check-in`. `metric-mood-4` is selected. This path edits; it does not prove first check-in.

## Gotchas

- Save stays disabled until the draft has at least one rating, a sleep duration, or a medication list.
- Tapping a selected rating clears that answer. Do not tap `metric-mood-4` twice unless the journey is proving clear.
- Sample data already stores today's mood as 4. A sample launch cannot prove the empty first-check-in path.
- `--sample` relaunch restores the seed. Persistence proof on sample mode must reopen the editor in the same session, not after relaunch.
- If `tidevibed://check-in` is opened while Settings or another sheet is showing, the editor does not replace that sheet. Dismiss the sheet first.
- Widget, reminder, and Siri entry points are real user paths, but this harness does not add a widget or speak to Siri. Report those entry points as unverified unless a later run covers them.
