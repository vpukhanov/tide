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

Tide’s app icon comes from `Tide/AppIcon.icon`. When updating it, confirm the iPhone and iPad Home Screen appearances and the icon displayed for the processed build in App Store Connect.

## UI regression checks

- [ ] Open the Journal with an empty store and with sample data. Verify Today, Trends, Insights, and History at a narrow iPhone width and in a wide iPad or split-view layout.
- [ ] Save a complete check-in and a partial one, then edit an existing one and clear individual answers. Verify the saved values, blank answers, history card, and trend gaps. Select another history month and return to today.
- [ ] If a time zone change puts a saved check-in after the current local date, verify that its history card opens the answers for viewing and that the editor becomes available when that date arrives.
- [ ] Check English and Russian, light and dark appearance, large Dynamic Type, and VoiceOver. Exercise metric selection and clearing, sleep duration entry, chart navigation, month navigation, and dismissing a sheet.

## Signed-device checks

- [ ] Upgrade from the previous TestFlight build without deleting the app. Verify existing check-ins remain readable and editable. Separately verify first launch on an empty installation.
- [ ] Save on one device and verify the entry appears on a second device signed into the same iCloud account. Edit on the second device and verify the update appears on the first.
- [ ] Add the widget and check its state before and after a save, then after the local day rolls over. Open today’s editor from the widget, the Shortcut, a reminder, and `tidevibed://check-in`, including with the app closed and with another sheet open.
- [ ] Verify reminder permission, selected delivery time, time-sensitive delivery when enabled, and suppression after a check-in is saved. Tide schedules up to 60 days ahead and refills the queue when the app becomes active.
- [ ] Verify sleep import and mood sharing with the expected permissions, then deny or revoke access and confirm a manual check-in still saves. Verify mood updates and clearing in Apple Health. Review the English and Russian Health permission prompts and Shortcut labels.
