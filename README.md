# Tide

Tide is an iPhone and iPad journal for daily check-ins. It includes a Home Screen widget, Shortcuts, reminders, iCloud sync, and optional Apple Health integration.

## Develop and test

Use Xcode 27.2 with the iOS 27.2 Simulator runtime. Open `Tide.xcodeproj` and choose a shared scheme.

- **Tide** runs the app with its regular storage and services. Its Test action starts the test host in sample mode.
- **Tide Sample Data** runs the app with a seeded in-memory journal, separate preferences, simulated notifications and Apple Health, and widget publishing disabled. The launch argument is available in Debug builds.

Run the simulator suite locally. The test script uses `jq` to validate string catalogs.

```sh
./scripts/test.sh
```

The script uses an iPhone 17 on iOS 27.2. To select another installed simulator, set `TIDE_TEST_DESTINATION`. Arguments after the script name are forwarded to `xcodebuild`.

```sh
TIDE_TEST_DESTINATION='platform=iOS Simulator,name=iPhone Duo,OS=27.2' ./scripts/test.sh
```

Run `./scripts/check-resources.sh` for project, property list, scheme, and string catalog checks without starting a simulator.

## Repository layout

- `Tide/App` wires up the app, routing, and the check-in workflow. `Tide/Features` contains the check-in editor, journal, and settings. `Tide/Services` contains storage, HealthKit, and reminders.
- `TideWidget` is the WidgetKit extension. `Packages/TideShared` contains the date, check-in, and widget contracts. The persisted SwiftData models also live there so future targets can use the same schema.
- `TideTests` contains the hosted unit tests. `Config/Version.xcconfig` sets the version and build number for the app and widget.
- [TestFlight and regression checks](docs/release.md) cover archive and upload through Xcode Organizer, plus signed-device verification.
- [Design prototypes](docs/design/README.md) records earlier journal layout explorations.

## Localization

The app and widget use English and Russian string catalogs. `TideShared` holds translations for shared metric copy. The Open Check-In intent uses the default bundle, so Tide and TideWidget each carry the same two Russian intent strings. Update both translations together. `check-resources.sh` checks their parity. Keep the package’s extracted keys for Xcode’s App Intents metadata.
