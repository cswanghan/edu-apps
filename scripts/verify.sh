#!/usr/bin/env bash
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
mode=build

case "$#" in
    0) ;;
    *)
        case "$1" in
            --storekit) mode=test; shift ;;
            -h|--help)
                printf 'Usage: %s [--storekit] [app-directory ...]\n' "$0"
                printf 'Set SIMULATOR_UDID to select a simulator explicitly.\n'
                exit 0
                ;;
        esac
        ;;
esac

if [ "$#" -eq 0 ]; then
    set -- inkhanzi elementa phonix atlasgo earscape cardseq poemsprout anatomia zipp chrono
fi

for app in "$@"; do
    if ! [[ "$app" =~ ^[a-z]+$ ]] || [ ! -f "$root/$app/project.yml" ]; then
        printf 'Unknown app directory: %s\n' "$app" >&2
        exit 2
    fi
done

simulator="$(
    if [ -n "${SIMULATOR_UDID:-}" ]; then
        printf '%s\n' "$SIMULATOR_UDID"
    else
        xcrun simctl list devices available -j | python3 -c '
import json
import re
import sys

candidates = []
for runtime, devices in json.load(sys.stdin)["devices"].items():
    match = re.search(r"[.]iOS-([0-9]+(?:-[0-9]+)*)", runtime)
    if not match:
        continue
    version = tuple(map(int, match[1].split("-")))
    for device in devices:
        kind = device.get("deviceTypeIdentifier", "")
        if kind.startswith("com.apple.CoreSimulator.SimDeviceType.iPhone"):
            priority = (
                device["name"] == "iPhone 16",
                version,
                device["name"].startswith("iPhone "),
                device["state"] == "Booted",
                device["name"],
            )
            candidates.append((priority, device["udid"]))

if not candidates:
    sys.exit("No available iPhone simulator. Install an iOS simulator runtime in Xcode.")
print(max(candidates)[1])
'
    fi
)"

verify_app() (
    set -e
    cd "$root/$1"
    local scheme
    scheme="$(awk '/^name: / { print $2; exit }' project.yml)"
    local derived_data="$root/.build/DerivedData/$scheme"
    local destination="platform=iOS Simulator,id=$simulator"

    printf '\nVerifying %s on %s\n' "$scheme" "$simulator"
    xcodegen generate
    swift test --package-path "Packages/${scheme}Core"
    xcodebuild -quiet -project "$scheme.xcodeproj" -scheme "$scheme" \
        -destination "$destination" -derivedDataPath "$derived_data" build

    if [ "$mode" = test ]; then
        xcodebuild -quiet -project "$scheme.xcodeproj" -scheme "$scheme" \
            -destination "$destination" -derivedDataPath "$derived_data" \
            -parallel-testing-enabled NO -test-timeouts-enabled YES \
            -maximum-test-execution-time-allowance 60 "-only-testing:${scheme}StoreKitTests" test
    fi
)

printf 'Verifying EduCoreKit\n'
swift build --package-path "$root/EduCoreKit" -c release
swift test --package-path "$root/EduCoreKit"

for app in "$@"; do
    verify_app "$app"
done

printf '\nVerification passed for EduCoreKit and %s.\n' "$*"
