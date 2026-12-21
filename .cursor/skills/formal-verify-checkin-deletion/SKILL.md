---
name: formal-verify-checkin-deletion
description: Model-check Tide CheckInStore deletion and iCloud merge so a deleted check-in or medication change cannot reappear from an older synced copy. Use when changing CheckInStore save/delete/reload, CheckInRecord revision or deletionRevision, DeletedCheckIn, or any path that writes those rows.
---

# Formal verification: check-in deletion and iCloud merge

A deleted Tide check-in must stay deleted when iCloud later delivers a copy written before that deletion. The same rule applies to a deleted medication list. If that promise breaks, mood, sleep, or medication data the user removed comes back in the journal.

This skill model-checks that promise. It does not drive the iPhone UI. UI journeys stay in `.cursor/skills/verify-tide/`.

## Property and harm

**Property.** After `CheckInStore.reload`, the visible entry for a day is a live `CheckInRecord`: its `deletionRevision` is at least the day's latest `DeletedCheckIn.revision`. Among live rows, the later deletion generation wins, then the higher `revision`, then `recordID`. Two devices that hold the same rows and tombstone show the same entry.

**Harm.** A deleted check-in or medication change reappears, or two phones disagree about whether that day is gone.

A save that has already seen the tombstone may create a new entry. `CheckInStoreTests.deletesDuplicateRecordsAndIgnoresLaterOfflineCopies` expects that. Do not treat a new post-deletion save as a resurrection.

## When a change touches the verified code

Run this check when the diff touches any of these, including a rename or a move:

| File | What the model describes |
| --- | --- |
| `Tide/Services/CheckIns/CheckInStore.swift` | `Records.init`, `save`, `delete`, `nextRevision`, `reload` |
| `Packages/TideShared/Sources/TideShared/CheckIns/CheckInRecord.swift` | `recordID`, `revision`, `deletionRevision`, `update` |
| `Packages/TideShared/Sources/TideShared/CheckIns/DeletedCheckIn.swift` | tombstone `day` and `revision` |
| `Tide/App/CheckInWorkflow.swift` | `refresh` calls `store.reload()` after remote change handling |
| `Tide/App/TideRootView.swift` | `onChange(of: store.remoteChangeCount)` calls `refreshDay()` |

Also run it when a new writer inserts, updates, or deletes `CheckInRecord` or `DeletedCheckIn`.

Covered functions as of the sync commit:

- `CheckInStore.Records.init(in:)` skips `record.deletionRevision < deletedThrough[day]`, then keeps the greatest `(deletionRevision, revision, recordID.uuidString)`.
- `CheckInStore.save` updates the live winner in place, or inserts a new `CheckInRecord` stamped with `records.deletedThrough[day] ?? 0`.
- `CheckInStore.delete` writes `DeletedCheckIn`, deletes every local row for that day, and may insert a retained row in the new deletion generation.
- `CheckInStore.nextRevision(after:)` returns `max(timestamp millis, revision + 1)`.
- `CheckInRecord.update(with:)` changes answers, medications, and `revision`. It does not change `deletionRevision`.

## How to run

From the repo root:

```sh
.cursor/skills/formal-verify-checkin-deletion/scripts/run-check.sh
```

The script pins TLA+ tools `v1.8.0` (`tla2tools.jar` SHA-256 `b6cd3c359d6b9f5ee8af6699fb8e0e87606cbbff644954fbe79fd8f4b68da6f7`). It uses a working Java 11+ on `PATH` or `JAVA_HOME`. If none works, it downloads Temurin JRE `21.0.13.1+2` into `.cursor/skills/formal-verify-checkin-deletion/.cache/` on macOS arm64 and checks SHA-256 `848feb1906c7de79de4f8391636042193fbd46eff86e26299506c4656f62c260`. Other platforms need Java 11+ already installed. The first download needs network.

A pass prints `Model checking completed. No error has been found.` The last confirmed run checked 570177 distinct states.

Read every TLC result with `/statechart`. On a failure, `/statechart` shows the shortest path in plain words. On a pass, it draws how the modeled store moves between states.

## Bounds and what is left out

The model is `tla/CheckInDeletion.tla` with `tla/CheckInDeletion.cfg`.

- Two devices, one `TideDay`.
- At most revision 5 and 7 record IDs.
- Answers and medications are present or absent. Metric values are not modeled.
- `nextRevision` is a single increasing counter, so two writes never share a revision.
- CloudKit may deliver records and tombstones in either order, and it may redeliver a row a device already deleted.
- Each import is followed by `reload`. Snapshot lag before `HistoryObserver` fires is out of scope.

Left out: a third device, more than one day, `CheckInDraft.resolving` and replacement confirmation, medication inheritance across days, wall-clock skew, two saves in the same millisecond, CloudKit last-writer-wins on one `recordID` by server time rather than `revision`, widget and Health side effects, and a crash between the steps inside one `context.save()`.

No SMT or other verifier runs on this Swift code. TLA+ is the check because the bug is a bad order of save, delete, and sync. The model has to stay a description of the Swift above. A pass covers these bounds, not the whole app.

## Real bug or modeling error

1. Read the `/statechart` path. Retell it with Tide names: which device saved, deleted, pushed, or pulled, and which `CheckInRecord` became visible.
2. Replay that sequence against `CheckInStore.Records.init`, `save`, and `delete`. If every step can happen in that Swift, it is a bug. Keep the finding. Do not weaken an invariant or the model to make TLC pass. Do not change product code unless the user asks.
3. If a step cannot happen in the Swift, the model is wrong. Fix the model so that step again matches code a reviewer can open. Keep one indivisible Swift step as one model action. Then rerun.
4. A save after the device has seen the deletion is allowed to show a new entry. That is not a resurrection.

Known modeling mistake from writing this skill: requiring deleted answers to stay hidden even after the other device saved a new check-in and synced it back. That path is intended.

## How to update the verification

If covered code changed, rewrite the model from the new Swift before you trust TLC. Write the update from the code, not from whatever makes the check pass. Change an invariant only when the promise changed on purpose, and cite the test, comment, or commit that says so.

Keep these maps:

- `Live` is the `deletionRevision < deletedThrough` skip in `Records.init`.
- `Beats` is the `(deletionRevision, revision, recordID)` comparison in `Records.init`.
- `SaveAnswers` / `SaveMeds` are `save`: in-place `update` of the live winner, or insert stamped with the seen tombstone.
- `DeleteCheckIn` / `DeleteMeds` are `delete(contents:)`.
- `PushRecords` / `PushTomb` / `PullRecords` / `PullTomb` are iCloud delivery, including records before tombstones.

After the model matches the code, run the check. Then break the new code the way the property guards against, such as dropping the `deletionRevision` skip or comparing only `revision`, and confirm TLC fails. Drop that break.

Move the sync commit forward only after you confirm that the model and the coverage table still describe the code at the new commit. A TLC pass on a stale model is not that confirmation.

If a later merge changed this code and nobody reran the skill, use `/maintain-formal-verification-skill`.

## Coverage record

- Sync commit: `a15238369e7db597ddecff0069d5c2a6a58cbc15`
- Last confirmed: 2026-12-21, model matches the functions listed above at that commit
- Last TLC result: pass, 570177 distinct states, depth 16
- Command: `.cursor/skills/formal-verify-checkin-deletion/scripts/run-check.sh`
- Tool: TLA+ tools v1.8.0
