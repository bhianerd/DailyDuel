#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
# The hosted runner is isolated. Never select or boot a local simulator here.
[[ "${GITHUB_ACTIONS:-}" == true && "${RUNNER_ENVIRONMENT:-}" == github-hosted ]] || exit 2
device=$(xcrun simctl list devices available -j | python3 -c '
import json, sys
devices = [(runtime, d) for runtime, group in json.load(sys.stdin)["devices"].items()
           if ".iOS-" in runtime for d in group if d["name"].startswith("iPhone")]
print(max(devices, key=lambda x: (x[1]["name"]=="iPhone 17", x[0], x[1]["name"]))[1]["udid"])')
xcodebuild build-for-testing -project DailyDuel.xcodeproj -scheme DailyDuel -destination "platform=iOS Simulator,id=$device" \
  -derivedDataPath .build/Xcode -parallel-testing-enabled NO \
  CODE_SIGNING_ALLOWED=NO -quiet
mkdir -p screenshots
python3 record.py "$device"
test -s screenshots/DailyDuel.mp4
xcrun xcresulttool export attachments --path .build/Practice.xcresult --output-path .build/attachments
python3 - <<'PY'
import json, pathlib, subprocess
folder = pathlib.Path(".build/attachments")
output = pathlib.Path("screenshots")
output.mkdir(exist_ok=True)
tests = json.loads((folder / "manifest.json").read_text())
for state in ("DailyDuel-board", "DailyDuel-solved"):
    item = next(a for test in tests for a in test["attachments"] if state in a["suggestedHumanReadableName"])
    subprocess.run(["sips", "-s", "format", "png", "-Z", "1200", folder / item["exportedFileName"],
                    "--out", output / (state + ".png")], check=True)
PY
