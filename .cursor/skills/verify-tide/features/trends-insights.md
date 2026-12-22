# Trends and notes

Trends plot mood, energy, irritability, restedness, and sleep over 30 days, 90 days, or the full journal. A journal note can appear above the charts after today's check-in when a recent stretch differs from the person's usual range.

## Sub-features

- `trends-visible` shows the Trends section after the journal has entries.
- `trends-period` switches `30 days`, `90 days`, and `All`.
- `trends-metrics` hides or shows individual metrics from the Metrics menu.
- `notes-quiet` shows Trends with no note on the ordinary sample journal.
- `notes-visible` shows one note above the charts on the note sample journal.
- `notes-dismiss` hides the current note after the close button.

## How to get to it (user POV)

- Open the journal after at least one check-in exists.
- Use the `30 days` / `90 days` / `All` control in Trends.
- Choose the Metrics filter button beside that control.
- Read a note above Trends when one is current, or tap the close button on the note title.

## Driving it with control-tide

Preconditions:

- Quiet Trends proof uses `control-tide launch --sample`. Empty journals do not show Trends.
- Note proof uses `control-tide launch --sample-note`.
- `control-tide doctor` reports the matching mode.
- Evidence directory is `/tmp/tide-verify-evidence/$TIDE_VERIFY_RUN_ID/trends-insights/`.

- **Trends present.** Run `wait-label "Trends"` and `wait-label "30 days"`. Charts labeled `Mood history`, `Energy history`, `Irritability history`, `Restedness history`, and `Sleep history` are present.
- **90 days.** Run `tap-label "90 days"`. The selected period is `90 days`.
- **All.** Run `tap-label All`. The selected period is `All`.
- **Hide a metric.** Run `tap-id trend-metrics`, then `tap-label Mood`. Mood history leaves the visible chart set. Open the menu again and restore Mood.
- **Quiet journal.** After `--sample`, confirm `Insights` is absent and `journal-note` is absent.
- **Note.** After `--sample-note`, run `wait-id journal-note`. The note sits above the charts. The title includes a sparkle symbol.
- **Dismiss.** Run `tap-id journal-note-dismiss`. The close button sits on the title row. `journal-note` leaves the journal.
- **Proof.** Return to `30 days`. Capture `trends-insights/sample-trends.debug.txt` and `trends-insights/sample-trends.png`. The screenshot shows Tide, Trends, and at least one metric chart.

## Gotchas

- `--empty` has no Trends section. Launching empty and looking for `Trends` is a failed precondition, not a missing control.
- Period titles are `30 days`, `90 days`, and `All`. Do not look for `Month` or `Quarter`.
- The Metrics button identifier is `trend-metrics`. Its visible label is `Metrics`.
- A note appears only after today's check-in is saved. Sample journals already include today.
- Do not require an illness name in the note. The journal stays unlabeled.
