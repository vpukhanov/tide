# Medication tracking in Tide

Tide records changes to the usual daily medication list and marks the dates in Trends. The compact check-in layout is the chosen direction. Each check-in question is optional. The green **Save check-in** button is enabled when there is at least one answer, including a medication change.

## Check-in and list editor

Place **Medications** after **Mood & Energy**. A person with no earlier list can answer **Do you take any medications you’d like to track?** by opening the list editor. Once they have recorded a list, show the list effective the previous day and ask whether it changed. Skipping carries the list forward. If that date already has an entry, show its saved list and let the person edit or remove that date’s change.

Use a flat SwiftUI editor with a divider between medications. Show the effective date and ask for the total usually taken per day. Each row has a medication name above the amount and unit fields, with placeholders and a remove button. **Add medication** adds a row. **Done** returns the valid list to the check-in. The check-in saves it with the other answers. Canceling the list editor leaves the check-in as it was. If all medications are removed from an existing list, save an empty list to record that none are being taken.

## Timeline and history

Save full lists only on explicit change dates. Use the same calendar-day key as check-ins. A list applies through the day before the next saved list. Before the first list the medication state is unknown. An empty list carries forward just like a nonempty list.

A historical edit changes what applies until the next saved snapshot. Later snapshots keep their saved contents and their displayed differences are recalculated. A boundary that becomes identical to the list before it remains saved, and its chart marker is omitted. Removing a historical change inherits the previous list. Deleting the journal answers on a date keeps any medication entry, which can be removed on its own.

Show up to two available items in each history card, in this order: mood, sleep, energy, irritability, restedness, medication change. A medication-only date can be opened and edited through history.

## Trends

Use a single row of static pill markers on the date axis. The existing date scrub reveals medication details in the chart tooltip. A list baseline shows the names and amounts. For subsequent changes, use plus, minus, and change icons with descriptive accessibility labels. A dose change reads **5 → 10 mg/day**. The amount uses its original unit, with both units shown when they differ. Historical editing is available through the check-in.

## Storage and scope

The manually entered lists use SwiftData and Tide’s existing CloudKit check-in sync. The standard journal export, widget, and reminders carry their existing fields. Medication details are recorded in Tide through the check-in form. The insight engine continues to use journal measurements.

## Earlier explorations

These are the original design explorations. The implemented SwiftUI editor, save button, chart selection, and history follow the decisions above.

[Browser mockup](medication-tracking.html) | [Compact check-in](medication-tracking-a.png) | [Inline card](medication-tracking-b.png) | [Change history](medication-tracking-c.png) | [Opt-in and editing](medication-tracking-setup.png)
