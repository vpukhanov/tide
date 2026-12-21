# Medications

A check-in can track a daily medication list. After save, the journal can show the list or a later medication change.

## Sub-features

- `meds-open` opens the medication list editor from a check-in.
- `meds-add` enters a name, daily amount, and unit.
- `meds-save` persists the list with the check-in.
- `meds-journal` shows the medication list on Today or in history when that is the summary.

## How to get to it (user POV)

- Open today's check-in.
- Choose `Track medications` or `Edit medication list`.
- Add a medication, choose Done, then save the check-in.

## Driving it with control-tide

Preconditions:

- Tide was launched with `control-tide launch --empty` so no sample answers hide a medication-only summary.
- `control-tide doctor` reports mode `empty`.
- Evidence directory is `/tmp/tide-verify-evidence/$TIDE_VERIFY_RUN_ID/medications/`.

- **Open check-in.** Run `tap-id first-check-in` and `wait-id medication-edit-list`.
- **Open list editor.** Run `tap-id medication-edit-list` and `wait-id medication-add`.
- **Add medication.** Run `type-id medication-name-0 Magnesium`, `type-id medication-amount-0 200`, and `type-id medication-unit-0 mg`. `medication-done` is enabled.
- **Apply list.** Run `tap-id medication-done`. The check-in shows `Magnesium`.
- **Save check-in.** Run `enabled-id check-in-save` and `tap-id check-in-save`. The journal returns.
- **Confirm.** Run `tap-id today-check-in`. The editor still shows `Magnesium`. Cancel with `tap-id check-in-cancel`.
- **Proof.** Capture `medications/after-save.debug.txt` and `medications/after-save.png`.

## Gotchas

- Done stays disabled until every row has a name, a positive amount, and a unit.
- A medication list alone is enough to save; ratings are optional.
- Sample check-ins do not include medications. A medications journey on `--sample` must add a list; it cannot assume one is already seeded.
- Clearing a medication-only check-in asks to remove the check-in. Do not treat that confirmation as a failed save.
