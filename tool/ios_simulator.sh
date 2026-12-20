#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
flutter pub get --enforce-lockfile
dart analyze --fatal-infos
flutter test --no-pub
flutter build ios --simulator --debug --no-pub
device="$(xcrun simctl list devices available --json | python3 -c '
import json,sys
devices=json.load(sys.stdin)["devices"]
phones=[d for runtime,items in devices.items() if ".iOS-" in runtime
        for d in items if d["name"].startswith("iPhone")]
if not phones:
    sys.exit("Install an iOS simulator runtime in Xcode")
print(next((d for d in phones if d["state"]=="Booted"), phones[-1])["udid"])
')"
xcrun simctl bootstatus "$device" -b
flutter test --no-pub integration_test/mobile_test.dart -d "$device"
