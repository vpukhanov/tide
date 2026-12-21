# Trends and insights

Trends plot mood, energy, irritability, restedness, and sleep over 30 days, 90 days, or the full journal. Insights summarize recent pairings once the sample or a long enough journal can support them.

## Sub-features

- `trends-visible` shows the Trends section after the journal has entries.
- `trends-period` switches `30 days`, `90 days`, and `All`.
- `trends-metrics` hides or shows individual metrics from the Metrics menu.
- `insights-visible` shows insight titles on the sample journal.

## How to get to it (user POV)

- Open the journal after at least one check-in exists.
- Use the `30 days` / `90 days` / `All` control in Trends.
- Choose the Metrics filter button beside that control.
- Scroll to Insights below the charts.

## Driving it with control-tide

Preconditions:

- Tide was launched with `control-tide launch --sample`. Empty journals do not show Trends.
- `control-tide doctor` reports mode `sample`.
- Evidence directory is `/tmp/tide-verify-evidence/$TIDE_VERIFY_RUN_ID/trends-insights/`.

- **Trends present.** Run `wait-label "Trends"` and `wait-label "30 days"`. Charts labeled `Mood history`, `Energy history`, `Irritability history`, `Restedness history`, and `Sleep history` are present.
- **90 days.** Run `tap-label "90 days"`. The selected period is `90 days`.
- **All.** Run `tap-label All`. The selected period is `All`.
- **Hide a metric.** Run `tap-id trend-metrics`, then `tap-label Mood`. Mood history leaves the visible chart set. Open the menu again and restore Mood.
- **Insights.** Run `swipe-up` until `Insights` is visible. Sample copy includes recent observations such as sleep and energy pairings.
- **Proof.** Return to `30 days`. Capture `trends-insights/sample-trends.debug.txt` and `trends-insights/sample-trends.png`. The screenshot shows Tide, Trends, and at least one metric chart.

## Gotchas

- `--empty` has no Trends section. Launching empty and looking for `Trends` is a failed precondition, not a missing control.
- Period titles are `30 days`, `90 days`, and `All`. Do not look for `Month` or `Quarter`.
- The Metrics button identifier is `trend-metrics`. Its visible label is `Metrics`.
- Insight titles depend on the sample seed relative to today. Assert that the Insights section and at least one insight header exist; do not require a specific title unless the seed is known to produce it on this date.
