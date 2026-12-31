#!/bin/bash
set -euo pipefail
if [[ "${GITHUB_EVENT_NAME:-}" != push || "${GITHUB_REF:-}" != refs/heads/main || "${GITHUB_REPOSITORY:-}" != bhianerd/DailyDuel ]]; then
    echo 'TestFlight skipped outside trusted main pushes.'
    exit 0
fi
for name in ASC_KEY_P8 ASC_KEY_ID ASC_ISSUER_ID TEAM_ID; do
    if [[ -z "${!name:-}" ]]; then
        echo "::notice::TestFlight skipped because $name is missing."
        exit 0
    fi
done
umask 077
out=$(mktemp -d)
trap 'rm -rf "$out"' EXIT
printf '%s\n' "$ASC_KEY_P8" > "$out/auth.p8"
unset ASC_KEY_P8
auth=(-allowProvisioningUpdates -authenticationKeyPath "$out/auth.p8" -authenticationKeyID "$ASC_KEY_ID" -authenticationKeyIssuerID "$ASC_ISSUER_ID")
xcodebuild -quiet -project DailyDuel.xcodeproj -scheme DailyDuel -configuration Release \
    -destination 'generic/platform=iOS' -archivePath "$out/DailyDuel.xcarchive" \
    DEVELOPMENT_TEAM="$TEAM_ID" CODE_SIGN_STYLE=Automatic CURRENT_PROJECT_VERSION="$GITHUB_RUN_NUMBER" \
    "${auth[@]}" archive
cat > "$out/options.plist" <<PLIST
<plist version="1.0"><dict>
<key>method</key><string>app-store-connect</string>
<key>destination</key><string>upload</string>
<key>signingStyle</key><string>automatic</string>
<key>teamID</key><string>$TEAM_ID</string>
<key>manageAppVersionAndBuildNumber</key><true/>
</dict></plist>
PLIST
xcodebuild -exportArchive -archivePath "$out/DailyDuel.xcarchive" -exportOptionsPlist "$out/options.plist" \
    -exportPath "$out/export" "${auth[@]}"
