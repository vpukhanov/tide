# Tide verification map

This directory is the maintained source for verifying the user-facing behavior of Tide. Read the index before driving the app, then use the matching feature file as the recipe.

## Baseline preconditions

- Export `TIDE_VERIFY_RUN_ID` to an unused token.
- Launch with `.cursor/skills/verify-tide/scripts/control-tide launch --empty` or `--sample`.
- `--empty` starts from a newly installed app and an empty SwiftData journal.
- `--sample` seeds the Debug sample journal, including today's check-in.
- Run `control-tide doctor` and require the printed UDID, mode, bundle `ru.pukhanov.Tide`, and evidence directory.
- Never drive an instance that was not started by this verification run.
- Evidence lives in `/tmp/tide-verify-evidence/$TIDE_VERIFY_RUN_ID`.

## Driving conventions

- Start every recipe from the baseline state unless its preconditions say otherwise.
- Prefer accessibility identifiers, then accessibility labels.
- Treat every command as literal. Keep quoted names and flags unchanged.
- Run UI actions through `control-tide ui`.
- Capture screenshots with `control-tide screenshot` or a `screenshot` line in the UI script.
- Restore the launch baseline after a mutation by relaunching the same mode. Do not remove proof artifacts during cleanup.

## Proof and skip reporting

- Capture the user action and the resulting state, not only the final screen.
- UI proof includes an XCUI hierarchy snapshot and a screenshot with Tide identity visible.
- Mutation proof includes a read-only second view of the stored value.
- Record the feature ID and entry point used with every artifact.
- Report an unreachable path with the attempted command and the unmet precondition.
- Do not report a skipped entry point as verified through a different path.

## Feature entry contract

Each feature file starts with an H1 title and one paragraph describing the user-visible behavior. It then uses exactly four H2 sections in this order.

1. `Sub-features` lists short IDs with one line for each behavior.
2. `How to get to it (user POV)` lists every user entry point.
3. `Driving it with control-tide` starts with `Preconditions:` and uses labeled bullets that pair each user action with an exact command and observable result.
4. `Gotchas` lists traps that can waste or invalidate a verification run.

Keep implementation details out of the map. Name only user paths, stable handles, required state, commands, and observable proof.

## Features

- [Daily check-in](./daily-check-in.md) covers first check-in, rating and sleep entry, save, cancel, and editing today's answers.
- [Journal](./journal.md) covers the empty journal, Today summary, history, and opening a past day.
- [Trends and insights](./trends-insights.md) covers the 30-day, 90-day, and All ranges, metric filters, and sample insights.
- [Settings and export](./settings-export.md) covers Settings, reminders, Apple Health toggles, and CSV export.
- [Medications](./medications.md) covers tracking a medication list from a check-in and seeing it on the journal.
