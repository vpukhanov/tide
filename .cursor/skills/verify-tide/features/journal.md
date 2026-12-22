# Journal

The journal is Tide's home screen. It shows Today, and once any check-in exists it also shows trends, an optional note, and a monthly history of days.

## Sub-features

- `journal-empty` shows the first-check-in invitation when the store has no entries.
- `journal-today` shows today's prompt or the saved summary.
- `journal-history` lists days in the visible month, including days with no entry.
- `journal-open-day` opens a history row for editing, backfill, or read-only viewing.
- `journal-month` moves to another month or returns to the current month.

## How to get to it (user POV)

- Launch Tide. The journal is the root screen.
- Dismiss a check-in, Settings, or month picker to return here.
- Scroll the journal to reach history below Today and Trends.

## Driving it with control-tide

Preconditions:

- Empty-journal proof uses `control-tide launch --empty` and doctor mode `empty`.
- History proof uses `control-tide launch --sample` and doctor mode `sample`. Sample data includes today and yesterday.
- Evidence directory is `/tmp/tide-verify-evidence/$TIDE_VERIFY_RUN_ID/journal/`.

- **Empty journal.** After `--empty`, run `wait-id first-check-in` and `wait-label "How are you feeling today?"`. History, Trends, and notes are absent.
- **Today after sample launch.** After `--sample`, run `wait-id today-check-in`. The control's label is `Edit today’s check-in`.
- **History.** Swipe until a history row is visible. Run `swipe-up`. Rows are labeled with the weekday, month, day, and year, for example a date label rather than an identifier.
- **Open yesterday.** Tap yesterday's history row by its date label. The editor opens with `check-in-cancel`. Sample yesterday mood is 5, so `metric-mood-5` is selected.
- **Month control.** Run `wait-id history-month`. On the current month the hint is `Choose month`.
- **Proof.** Capture the sample journal. Run `snapshot` and `screenshot` to `journal/sample-home.debug.txt` and `journal/sample-home.png`. The artifacts show `Tide Journal` and today's saved summary.

## Gotchas

- An empty launch has no history list. A history journey on `--empty` fails until a check-in is saved.
- History row labels are localized dates. Build the label from the simulator's current locale and calendar day; do not hard-code yesterday's English string without checking the device date.
- iPhone Duo can split Today and history into two columns. The default proof device is iPhone 17, which stacks them.
- Days after the current local date open read-only. Do not treat a lock icon day as an editable check-in.
