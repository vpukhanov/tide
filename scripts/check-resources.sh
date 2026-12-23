#!/bin/bash
set -euo pipefail

cd "$(dirname -- "$0")/.."

plutil -lint -s Tide.xcodeproj/project.pbxproj \
    Tide/{Info.plist,Tide.entitlements,PrivacyInfo.xcprivacy} \
    TideWidget/{Info.plist,TideWidget.entitlements,PrivacyInfo.xcprivacy} \
    fastlane/capture/TideCapture.xcodeproj/project.pbxproj
xmllint --noout Tide.xcodeproj/xcshareddata/xcschemes/*.xcscheme \
    fastlane/capture/TideCapture.xcodeproj/xcshareddata/xcschemes/*.xcscheme

jq --exit-status --slurp 'all(.[]; (.sourceLanguage | type) == "string" and (.strings | type) == "object")' \
    Tide/*.xcstrings TideWidget/*.xcstrings Packages/TideShared/Sources/TideShared/Resources/*.xcstrings >/dev/null

# The intent resolves its metadata from the main bundle in each target.
if ! jq --exit-status --slurp --arg description "Open today's check-in in Tide." '
    def translations:
        . as $catalog
        | ["Open Daily Check-In", $description]
        | map($catalog.strings[.].localizations.ru.stringUnit);
    (.[0] | translations) as $app
    | ($app == (.[1] | translations))
      and ($app | all(.[]; .state == "translated" and (.value | type == "string" and length > 0)))
' Tide/Localizable.xcstrings TideWidget/Localizable.xcstrings >/dev/null; then
    printf '%s\n' 'Russian Open Check-In intent strings must be translated and match in both target catalogs.' >&2
    exit 1
fi

# Every spoken phrase needs the app name. Keep parameterized phrases usable in both languages.
if ! jq --exit-status '
    def tokens: [scan("[$][{][^}]+[}]")] | sort;
    def phrases: .state == "translated" and (.values | length > 0 and all(.[]; contains("${applicationName}")));
    .strings | length > 0 and all(.[];
        .localizations.en.stringSet as $en | .localizations.ru.stringSet as $ru
        | ($en | phrases) and ($ru | phrases)
          and (($en.values | map(tokens) | unique) == ($ru.values | map(tokens) | unique)))
' Tide/AppShortcuts.xcstrings >/dev/null; then
    printf '%s\n' 'Shortcut phrases must include the app name and use matching English and Russian parameters.' >&2
    exit 1
fi

python3 ./scripts/check-localizations.py

printf '%s\n' 'Project resources and Russian intent translations passed validation.'
