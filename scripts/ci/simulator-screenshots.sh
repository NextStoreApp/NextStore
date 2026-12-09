#!/bin/bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$ROOT_DIR"

SCREENSHOTS_DIR="$ROOT_DIR/screenshots"
BUILD_DIR="$ROOT_DIR/build/sim"
mkdir -p "$SCREENSHOTS_DIR" "$BUILD_DIR"

LOG_FILE="$SCREENSHOTS_DIR/logs.txt"
CRASH_MARKER="$BUILD_DIR/.screenshot-run-start"
: > "$LOG_FILE"
touch "$CRASH_MARKER"

UDID=""
BUNDLE_ID=""
RESIGNED=false

log()
{
    echo "[simulator-screenshots] $*"
}

recent_crash_report()
{
    local reports_dir="$HOME/Library/Logs/DiagnosticReports"
    [[ -d "$reports_dir" ]] || return 1

    local report
    report="$(find "$reports_dir" -maxdepth 1 \( -iname 'SideStore*.ips' -o -iname 'SideStore*.crash' \) -newer "$CRASH_MARKER" -print 2>/dev/null | head -n 1)"
    [[ -n "$report" ]]
}

collect_diagnostics()
{
    set +e
    {
        echo "SideStore simulator diagnostics"
        echo "Generated: $(date -u '+%Y-%m-%dT%H:%M:%SZ')"
        echo

        if [[ -n "$UDID" ]]; then
            echo "--- simctl log show (process SideStore, last 5 minutes) ---"
            xcrun simctl spawn "$UDID" log show --last 5m --style compact --predicate 'process == "SideStore"' 2>&1 | tail -n 300
            echo
        fi

        echo "--- recent SideStore crash reports ---"
        local reports_dir="$HOME/Library/Logs/DiagnosticReports"
        if [[ -d "$reports_dir" ]]; then
            local report found=false
            while IFS= read -r report; do
                found=true
                echo "--- $(basename "$report") ---"
                head -c 8000 "$report"
                echo
            done < <(find "$reports_dir" -maxdepth 1 \( -iname 'SideStore*.ips' -o -iname 'SideStore*.crash' \) -newer "$CRASH_MARKER" -print 2>/dev/null | sort)
            if [[ "$found" == false ]]; then
                echo "No recent SideStore crash reports found."
            fi
        else
            echo "DiagnosticReports directory not found."
        fi
    } >> "$LOG_FILE" 2>&1
}

on_exit()
{
    local status=$?
    if [[ $status -ne 0 ]]; then
        collect_diagnostics
        echo "[simulator-screenshots] Failed; diagnostics written to $LOG_FILE" >&2
    fi
    exit "$status"
}
trap on_exit EXIT

select_simulator()
{
    local devices_json="$BUILD_DIR/simctl-devices.json"
    xcrun simctl list devices available --json > "$devices_json"
    python3 - "$devices_json" <<'PY'
import json
import sys

with open(sys.argv[1]) as f:
    data = json.load(f)

fallback = None
for runtime, devices in data.get("devices", {}).items():
    if "iOS" not in runtime:
        continue
    for device in devices:
        if not device.get("isAvailable", False):
            continue
        name = device.get("name", "")
        if not name.startswith("iPhone"):
            continue
        if name == "iPhone 17 Pro":
            print(device["udid"])
            sys.exit(0)
        if fallback is None:
            fallback = device

if fallback is not None:
    print(fallback["udid"])
PY
}

create_simulator()
{
    local spec_file="$BUILD_DIR/simulator-spec.txt"
    python3 - <<'PY' > "$spec_file"
import json
import subprocess
import sys

devicetypes = json.loads(subprocess.check_output(["xcrun", "simctl", "list", "devicetypes", "--json"]))
runtimes = json.loads(subprocess.check_output(["xcrun", "simctl", "list", "runtimes", "--json"]))

def version_key(version):
    parts = []
    for part in str(version).split("."):
        parts.append(int(part) if part.isdigit() else 0)
    return tuple(parts)

available_runtimes = [
    runtime for runtime in runtimes.get("runtimes", [])
    if runtime.get("isAvailable", True) and ("iOS" in runtime.get("name", "") or ".iOS-" in runtime.get("identifier", ""))
]
if not available_runtimes:
    sys.exit("No available iOS simulator runtimes found")

runtime = max(available_runtimes, key=lambda item: version_key(item.get("version", "0")))
supported = {item.get("identifier") for item in runtime.get("supportedDeviceTypes", [])}
devices = [
    device for device in devicetypes.get("devicetypes", [])
    if device.get("name", "").startswith("iPhone") and (not supported or device.get("identifier") in supported)
]
if not devices:
    sys.exit("No iPhone simulator device types found")

device = next((item for item in devices if item.get("name") == "iPhone 17 Pro"), devices[-1])
print(device["identifier"] + "\t" + runtime["identifier"])
PY

    local device_type runtime
    IFS=$'\t' read -r device_type runtime < "$spec_file"
    xcrun simctl create "Screenshots iPhone" "$device_type" "$runtime"
}

expand_entitlements()
{
    python3 - "$1" "$2" "$BUNDLE_ID" <<'PY'
import sys

source, destination, bundle_id = sys.argv[1:4]
with open(source) as f:
    text = f.read()
text = text.replace("$(APP_GROUP_IDENTIFIER)", "group." + bundle_id)
with open(destination, "w") as f:
    f.write(text)
PY
}

resign_app()
{
    local app_path="$1"
    local app_entitlements="$BUILD_DIR/SideStore-expanded.entitlements"
    local widget_entitlements="$BUILD_DIR/AltWidget-expanded.entitlements"

    expand_entitlements "AltStore/AltStoreFree.entitlements" "$app_entitlements"
    expand_entitlements "AltWidget/AltWidgetExtension.entitlements" "$widget_entitlements"

    if [[ -d "$app_path/Frameworks" ]]; then
        local item
        while IFS= read -r -d '' item; do
            codesign --force --sign - "$item"
        done < <(find "$app_path/Frameworks" -depth \( -name '*.dylib' -o -name '*.framework' \) -print0)
    fi

    if [[ -d "$app_path/PlugIns" ]]; then
        local appex
        for appex in "$app_path"/PlugIns/*.appex; do
            [[ -e "$appex" ]] || continue
            if [[ "$(basename "$appex")" == "AltWidgetExtension.appex" ]]; then
                codesign --force --sign - --entitlements "$widget_entitlements" "$appex"
            else
                codesign --force --sign - "$appex"
            fi
        done
    fi

    codesign --force --sign - --entitlements "$app_entitlements" "$app_path"
    RESIGNED=true
}

try_launch()
{
    local wait_time="$1"
    shift

    local output status
    set +e
    output="$(xcrun simctl launch --terminate-running-process "$UDID" "$BUNDLE_ID" "$@" 2>&1)"
    status=$?
    set -e
    if [[ -n "$output" ]]; then
        echo "$output"
    fi
    if [[ $status -ne 0 ]]; then
        return "$status"
    fi

    sleep "$wait_time"
    if recent_crash_report; then
        echo "[simulator-screenshots] SideStore produced a crash report after launch"
        return 1
    fi
    touch "$CRASH_MARKER"
}

launch_app_with_recovery()
{
    local wait_time="$1"
    shift

    if try_launch "$wait_time" "$@"; then
        return 0
    fi

    if [[ "$RESIGNED" == true ]]; then
        echo "[simulator-screenshots] Launch failed after ad-hoc re-signing" >&2
        return 1
    fi

    log "Plain installation failed to launch or crashed; ad-hoc re-signing and retrying"
    resign_app "$APP_PATH"
    xcrun simctl uninstall "$UDID" "$BUNDLE_ID" >/dev/null 2>&1 || true
    xcrun simctl install "$UDID" "$APP_PATH"

    if try_launch "$wait_time" "$@"; then
        return 0
    fi

    echo "[simulator-screenshots] Launch failed after ad-hoc re-signing" >&2
    return 1
}

set_appearance()
{
    xcrun simctl ui "$UDID" appearance "$1"
    sleep 1
}

log "Building SideStore for the iOS Simulator"
xcodebuild build \
    -project AltStore.xcodeproj \
    -scheme SideStore \
    -configuration Release \
    -sdk iphonesimulator \
    -destination 'generic/platform=iOS Simulator' \
    -derivedDataPath "$BUILD_DIR" \
    CODE_SIGNING_REQUIRED=NO \
    CODE_SIGNING_ALLOWED=YES \
    AD_HOC_CODE_SIGNING_ALLOWED=YES \
    CODE_SIGN_IDENTITY=- \
    CODE_SIGN_STYLE=Manual \
    DEVELOPMENT_TEAM=XYZ0123456 \
    ORG_IDENTIFIER=com.SideStore \
    ARCHS=arm64 \
    ONLY_ACTIVE_ARCH=YES \
    2>&1 | xcbeautify --renderer github-actions

PRODUCTS_DIR="$BUILD_DIR/Build/Products/Release-iphonesimulator"
APP_PATH="$PRODUCTS_DIR/SideStore.app"
if [[ ! -d "$APP_PATH" ]]; then
    APP_PATH="$(find "$PRODUCTS_DIR" -mindepth 1 -maxdepth 1 -type d -name '*.app' -print 2>/dev/null | head -n 1)"
fi
if [[ -z "$APP_PATH" || ! -d "$APP_PATH" ]]; then
    echo "[simulator-screenshots] Built app not found in $PRODUCTS_DIR" >&2
    exit 1
fi

BUNDLE_ID="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$APP_PATH/Info.plist")"
log "Built $APP_PATH with bundle identifier $BUNDLE_ID"

simulated_entitlements="$(find "$BUILD_DIR/Build/Intermediates.noindex" -path '*/SideStore.build/Entitlements-Simulated.plist' -print 2>/dev/null | head -n 1)"
if [[ -n "$simulated_entitlements" ]]; then
    log "Simulated entitlements: $simulated_entitlements"
    plutil -p "$simulated_entitlements" || true
else
    log "No SideStore Entitlements-Simulated.plist found"
fi

log "Ad-hoc re-signing app with App Group entitlements"
resign_app "$APP_PATH"
codesign --verify --deep --strict --verbose=2 "$APP_PATH" 2>&1 || true

UDID="$(select_simulator)"
if [[ -z "$UDID" ]]; then
    log "No available iPhone simulator found; creating one"
    UDID="$(create_simulator)"
fi
if [[ -z "$UDID" ]]; then
    echo "[simulator-screenshots] Unable to select or create an iPhone simulator" >&2
    exit 1
fi
log "Using simulator $UDID"

xcrun simctl shutdown "$UDID" >/dev/null 2>&1 || true
xcrun simctl erase "$UDID"
xcrun simctl boot "$UDID"
xcrun simctl bootstatus "$UDID" -b
xcrun simctl status_bar "$UDID" override --time 9:41 --batteryState charged --batteryLevel 100 --cellularBars 4 --wifiBars 3

log "Installing app"
xcrun simctl install "$UDID" "$APP_PATH"
xcrun simctl get_app_container "$UDID" "$BUNDLE_ID" groups 2>&1 || true

log "Capturing onboarding screenshots"
set_appearance light
launch_app_with_recovery 8 -NextStoreScreenshotRoute onboarding
xcrun simctl io "$UDID" screenshot "$SCREENSHOTS_DIR/light-onboarding.png"

set_appearance dark
launch_app_with_recovery 8 -NextStoreScreenshotRoute onboarding
xcrun simctl io "$UDID" screenshot "$SCREENSHOTS_DIR/dark-onboarding.png"

log "Capturing main screen screenshots"
first_main_launch=true
for appearance in light dark; do
    set_appearance "$appearance"
    for route in myApps news browse sources settings settings-app-options settings-theme settings-anisette settings-backup settings-pairing; do
        wait_time=8
        if [[ "$first_main_launch" == true ]]; then
            wait_time=25
            first_main_launch=false
        fi

        log "Capturing $appearance-$route.png"
        launch_app_with_recovery "$wait_time" -hasCompletedOnboarding YES -NextStoreScreenshotRoute "$route"
        xcrun simctl io "$UDID" screenshot "$SCREENSHOTS_DIR/$appearance-$route.png"
    done
done

xcrun simctl terminate "$UDID" "$BUNDLE_ID" >/dev/null 2>&1 || true
xcrun simctl status_bar "$UDID" clear >/dev/null 2>&1 || true
log "Screenshots written to $SCREENSHOTS_DIR"
