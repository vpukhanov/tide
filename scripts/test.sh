#!/bin/bash
set -euo pipefail

cd "$(dirname -- "$0")/.."
./scripts/check-resources.sh

destination=${TIDE_TEST_DESTINATION:-platform=iOS Simulator,name=iPhone 17,OS=27.2}
exec xcodebuild -project Tide.xcodeproj -scheme Tide -destination "$destination" \
    -parallel-testing-enabled NO test "$@"
