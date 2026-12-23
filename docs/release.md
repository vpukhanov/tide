# TestFlight release

## Prepare the build

1. Run `./scripts/test.sh` and review the relevant UI flows below.
2. Set the next unused build number in [`Config/Version.xcconfig`](../Config/Version.xcconfig) and update the marketing version as needed. Tide and TideWidget inherit both values.
3. In Xcode, check automatic signing for **Tide** and **TideWidget** with the intended Apple Developer team. Both targets use the same App Group. Tide also uses HealthKit, Time Sensitive Notifications, iCloud with CloudKit, and background remote notifications for SwiftData sync.
4. If the CloudKit schema changed, test against the development environment and deploy the verified schema to Production in CloudKit Console. [Deploying an iCloud container’s schema](https://developer.apple.com/documentation/cloudkit/deploying-an-icloud-container-s-schema)

## Archive and upload in Xcode

1. Open `Tide.xcodeproj`, select the **Tide** scheme, choose **Any iOS Device (arm64)**, then choose **Product > Archive**.
2. Select the archive in Organizer. Verify the version and build number. For signing, metadata, or resource changes, use **Show in Finder** to inspect `Products/Applications/Tide.app` and its `PlugIns/TideWidget.appex`. Their `Info.plist` values for `CFBundleShortVersionString` and `CFBundleVersion` should match. Check that both bundles contain their privacy manifests and that the widget carries the expected App Group entitlement.
3. Select **Distribute App** and choose the TestFlight option for the intended audience. Use the build number from the project if Organizer offers to manage it automatically. Finish the upload in Organizer, then check processing and the final build number in App Store Connect. [Apple’s Xcode distribution guide](https://developer.apple.com/documentation/xcode/distributing-your-app-for-beta-testing-and-releases)
4. Install the processed build from TestFlight on a signed-in device and run the signed-device checks below before expanding access to testers.

Tide’s app icon comes from `Tide/AppIcon.icon`. When updating it, confirm the iPhone Home Screen appearance and the icon displayed for the processed build in App Store Connect.

## App Store listing

English and Russian listing text lives in `fastlane/metadata/`. Screenshots live in `fastlane/screenshots/{en-US,ru}/`. `AppStore/Header/` stays the product-page header art. Review name, phone, email, demo user, and demo password stay in App Store Connect and are gitignored if Fastlane writes them locally.

`bundle exec fastlane listing` uploads metadata from git. `bundle exec fastlane screenshots` uploads the screenshot sets. Both skip the binary and leave `submit_for_review` false. They need an editable App Store version. Do not run them on every `main` push. The [App Store listing workflow](../.github/workflows/app-store-listing.yml) runs either lane on `workflow_dispatch` only.

What's New for `2027.1` is in `fastlane/metadata/{en-US,ru}/release_notes.txt`. Keep those files current before submitting that version.

## App Store submit

The [App Store listing workflow](../.github/workflows/app-store-listing.yml) stays the path for listing or screenshot uploads. Those lanes still leave `submit_for_review` false and do not create a git tag.

After signed-device checks, attach a processed build and submit with the [App Store submit workflow](../.github/workflows/app-store-submit.yml). Dispatch it from `main` and pass the processed build number. The workflow does not pick the latest build. It replaces the remote screenshot sets with the files in git, then submits. It fails if What's New is missing, if App Store Connect has no review first name, last name, phone, or email, or if that build is missing, unprocessed, or expired. Review contact stays in App Store Connect. Do not download it into git.

Record the submitted commit SHA from the workflow summary. If App Review rejects the version, fix the issue, submit again from the new `main` commit, and do not move an existing marketing-version tag.

## GitHub release

After App Review accepts the version, run the [GitHub release workflow](../.github/workflows/github-release.yml) from `main` and pass the submitted commit SHA. Automatic acceptance polling is not used. The workflow checks App Store Connect, tags `MARKETING_VERSION`, and publishes a GitHub Release whose notes are the English and Russian `release_notes.txt` files. It stops if the version is only `Accepted`, because that status means another item in the submission was rejected. If that tag already exists, the workflow stops and does not move it. Do not attach an IPA.

## UI regression checks

- [ ] Open the Journal with an empty store and with sample data. Verify Today, Trends, notes, and History on iPhone and on both displays of iPhone Duo. Fold and unfold the device with a check-in open to confirm the draft stays intact.
- [ ] Save a complete check-in and a partial one, then edit an existing one and clear individual answers. Verify the saved values, blank answers, history card, and trend gaps. Select another history month and return to today.
- [ ] If a time zone change puts a saved check-in after the current local date, verify that its history card opens the answers for viewing and that the editor becomes available when that date arrives.
- [ ] Check English and Russian, light and dark appearance, large Dynamic Type, and VoiceOver. Exercise metric selection and clearing, sleep duration entry, chart navigation, month navigation, and dismissing a sheet.

## Signed-device checks

- [ ] Upgrade from the previous TestFlight build without deleting the app. Verify existing check-ins remain readable and editable. Separately verify first launch on an empty installation.
- [ ] Save on one device and verify the entry appears on a second device signed into the same iCloud account. Edit on the second device and verify the update appears on the first.
- [ ] Add the widget and check its state before and after a save, then after the local day rolls over. Open today’s editor from the widget, the Shortcut, a reminder, and `tidevibed://check-in`, including with the app closed and with another sheet open.
- [ ] Verify reminder permission, selected delivery time, time-sensitive delivery when enabled, and suppression after a check-in is saved. Tide schedules up to 60 days ahead and refills the queue when the app becomes active.
- [ ] Verify sleep import and mood sharing with the expected permissions, then deny or revoke access and confirm a manual check-in still saves. Verify mood updates and clearing in Apple Health. Review the English and Russian Health permission prompts and Shortcut labels.

## Siri and Shortcuts checks

Use fictional records on a dedicated device. [Siri Evaluations](https://developer.apple.com/documentation/sirievaluations/evaluating-your-apps-integration-with-siri) executes real actions. The simulator suite exercises action dispatch and the editor without running Siri.

1. For the [Siri AI Developer Preview](https://developer.apple.com/documentation/appintents/siri-ai-developer-preview), use a supported physical device with iOS 27.3 or later and Siri AI set up in English. Sign Tide and TideIntentTests with the same development team. In the **Tide** scheme's Test action, enable `TIDE_RUN_SIRI_EVALUATIONS=1` locally and run `siriCallsExpectedActions`. Leave the setting disabled in the shared scheme. Try the same requests manually in internal TestFlight.
2. Check both existing phrases, “Open my check-in in Tide” and “Check in with Tide,” with Tide closed and with Settings open. Ask for yesterday and a named date. Confirm the editor opens the intended day and leaves an already open draft intact.
3. Ask “Did I check in today in Tide?” before and after saving a partial entry. Confirm the answer count, Start or Edit action, and absence of saved values. Ask for an energy trend with sparse and well-populated journals. Test locked-device requests and verify the device requires unlock before showing private information.
4. Ask “In Tide, I slept seven hours and twenty minutes and my energy was low.” Verify 7 hr 20 min and Low on the waking day. Cancel and reopen to verify nothing changed. Repeat and save. Confirm replacements explicitly, preserve unrelated answers and medications, and check the reminder, widget and optional Health sharing after Save.
5. Test external TestFlight separately. Custom Siri AI tools are inactive there during the preview. Verify the English and Russian phrases in `Tide/AppShortcuts.xcstrings`, launch from Spotlight, and configure **Prepare Check-In** with typed values in Shortcuts.
