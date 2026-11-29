#!/bin/bash
set -euo pipefail

cd "$(dirname -- "$0")/.."

plutil -lint -s Tide.xcodeproj/project.pbxproj \
    Tide/{Info.plist,Tide.entitlements,PrivacyInfo.xcprivacy} \
    TideWidget/{Info.plist,TideWidget.entitlements,PrivacyInfo.xcprivacy}
xmllint --noout Tide.xcodeproj/xcshareddata/xcschemes/*.xcscheme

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

printf '%s\n' 'Project resources and Russian intent translations passed validation.'
