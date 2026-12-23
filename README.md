# Tide

Tide is a daily check-in journal for iPhone. It includes a Home Screen widget, Shortcuts, reminders, iCloud sync, and optional Apple Health integration.

## Develop and test

Use Xcode 27.3 with the iOS 27.3 Simulator runtime. Tide still runs on iOS 27.2. Open `Tide.xcodeproj` and choose a shared scheme.

- **Tide** runs the app with its regular storage and services. Its Test action starts the test host in sample mode.
- **Tide Sample Data** runs the app with a seeded in-memory journal, separate preferences, simulated notifications and Apple Health, and widget publishing disabled. The launch argument is available in Debug builds.

Run the simulator suite locally. The test script uses `jq` to validate string catalogs.

```sh
./scripts/test.sh
```

The script uses an iPhone 17 on iOS 27.3. To select another installed simulator, set `TIDE_TEST_DESTINATION`. Arguments after the script name are forwarded to `xcodebuild`.

```sh
TIDE_TEST_DESTINATION='platform=iOS Simulator,name=iPhone Duo,OS=27.2' ./scripts/test.sh
```

Run `./scripts/check-resources.sh` for project, property list, scheme, and string catalog checks without starting a simulator.

## Siri and Shortcuts

Tide exposes six actions. Each requires the device running Tide to be unlocked.

| Action | What it does |
| --- | --- |
| Open Daily Check-In | “Check in with Tide” opens today's editor. The widget uses the same action. |
| Open Yesterday’s Check-In | Opens yesterday for editing or backfilling. |
| Open Check-In by Date | Opens a chosen day. Existing future entries are read-only after a time zone change. |
| Get Today’s Check-In Status | Returns the date, whether an entry exists and the number of answered questions. A saved medication change alone counts as an entry with zero answers. |
| Prepare Check-In | Opens an unsaved draft with the supplied date, sleep duration and ratings. Omitted answers are preserved. Sleep belongs to the day of waking. |
| Get Recent Trend | Returns the current journal note for one metric, or a quiet sentence that there is no current note. |

The first three actions, status and trends have English and Russian App Shortcut phrases. Configure **Prepare Check-In** in Shortcuts with the fields you need. In the [Siri AI Developer Preview](https://developer.apple.com/documentation/appintents/siri-ai-developer-preview), try “In Tide, I slept seven hours and twenty minutes and my energy was low.” Review the proposed answers before saving.

All six actions adopt `ToolIntent` in iOS 27.3 availability extensions so they also work as ordinary App Intents on 27.2. [Apple’s migration guidance](https://developer.apple.com/documentation/appintents/bringing-custom-actions-and-content-to-siri) explains why the Siri tools must cover every App Shortcut. Keep the provider for other system surfaces and for devices without the preview. The app and widget link TideShared statically, so Xcode 27.3 includes its intent metadata automatically.

## Repository layout

- `Tide/App` wires up the app, routing, and the check-in workflow. `Tide/Features` contains the check-in editor, journal, and settings. `Tide/Services` contains storage, HealthKit, and reminders.
- `TideWidget` is the WidgetKit extension. `Packages/TideShared` contains the date, check-in, and widget contracts. The persisted SwiftData models also live there so future targets can use the same schema.
- `TideTests` contains the hosted unit tests. `TideIntentTests` exercises the actions through App Intents Testing with sample data. `Config/Version.xcconfig` sets the version and build number for the app and widget.
- [TestFlight and regression checks](docs/release.md) cover Fastlane TestFlight upload, App Store listing and screenshots, plus signed-device verification.
- `bundle exec fastlane capture` retakes the English and Russian iPhone 17 and iPhone Duo App Store screenshots into `fastlane/screenshots`.
- [Design prototypes](docs/design/README.md) records earlier journal layout explorations.

## Website

The English and Russian landing pages and privacy policies are static files in [Landing](Landing/). Preview them with `python3 -m http.server 8000 --bind 127.0.0.1 --directory Landing` and open [localhost:8000](http://localhost:8000/).

1. In [Settings → Pages](https://github.com/vpukhanov/tide/settings/pages), choose **GitHub Actions** as the source. The [Pages workflow](.github/workflows/pages.yml) publishes only `Landing/` on changes to that folder or workflow on `main`. You can also run it manually.
2. Save `tide.pukhanov.ru` as the custom domain in the same settings before changing DNS. [GitHub Pages ignores the CNAME file when deploying through Actions](https://docs.github.com/en/pages/configuring-a-custom-domain-for-your-github-pages-site/managing-a-custom-domain-for-your-github-pages-site#configuring-a-subdomain).
3. In DNS for `pukhanov.ru`, point the `tide` CNAME to `vpukhanov.github.io`. Enable **Enforce HTTPS** in Pages once the certificate is ready.

If your [GitHub plan](https://docs.github.com/en/pages/getting-started-with-github-pages/what-is-github-pages) doesn’t support Pages from a private repository, you can publish the contents of `Landing/` from the root of a separate public repository under the same account. This includes the [CNAME file](Landing/CNAME) for branch publishing.

## Localization

The app and widget use English and Russian string catalogs. `TideShared` holds translations for shared metric copy. The Open Check-In intent uses the default bundle, so Tide and TideWidget each carry the same two Russian intent strings. Update both translations together. `check-resources.sh` checks their parity. The pending check-in error in `CheckInRoute` also uses the default bundle, so Tide carries that Russian string. Keep the package’s extracted keys for Xcode’s App Intents metadata.

Every user-facing string the app shows, including journal notes, needs a localization for each language in `knownRegions`. Dates, numbers, and metric labels inside a note follow the language the app is using. Russian note durations after `около` use the genitive. `scripts/check-localizations.py` fails when a catalog entry or a Swift UI string is missing English or Russian in the catalog for the bundle that shows it. `./scripts/check-resources.sh` runs that check.
