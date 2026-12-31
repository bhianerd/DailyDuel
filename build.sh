#!/bin/bash
set -eo pipefail
cd "$(dirname "$0")"
xcodebuild -project DailyDuel.xcodeproj -scheme DailyDuel -destination 'generic/platform=iOS Simulator' -derivedDataPath .build/Xcode CODE_SIGNING_ALLOWED=NO -jobs 2 build | tail -5
