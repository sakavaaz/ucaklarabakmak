#!/usr/bin/env bash
# Capture deterministic UI screenshots on iOS Simulator (CI: macos-15-intel).
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"
OUT="${ROOT}/ci-screenshots"
rm -rf "$OUT"
mkdir -p "$OUT"

sudo xcode-select -s /Applications/Xcode.app/Contents/Developer
brew install xcodegen
xcodegen generate

SIM_NAME="iPhone 16 Pro"
UDID="$(xcrun simctl list devices available | grep "$SIM_NAME" | head -1 | sed -E 's/.*\(([0-9A-F-]+)\).*/\1/')"
if [ -z "$UDID" ]; then
  echo "No simulator named $SIM_NAME; falling back to first available iPhone"
  UDID="$(xcrun simctl list devices available | grep -m1 "iPhone" | sed -E 's/.*\(([0-9A-F-]+)\).*/\1/')"
fi
xcrun simctl boot "$UDID" 2>/dev/null || true
xcrun simctl bootstatus "$UDID" -b

DERIVED="${ROOT}/DerivedDataScreenshots"
xcodebuild \
  -project UcaklaraBak.xcodeproj \
  -scheme UcaklaraBak \
  -configuration Debug \
  -sdk iphonesimulator \
  -destination "platform=iOS Simulator,id=$UDID" \
  -derivedDataPath "$DERIVED" \
  CODE_SIGNING_ALLOWED=YES \
  CODE_SIGN_IDENTITY=- \
  AD_HOC_CODE_SIGNING_ALLOWED=YES \
  build

APP="$(find "$DERIVED" -path '*/Debug-iphonesimulator/UcaklaraBak.app' -type d | head -1)"
test -d "$APP"
while IFS= read -r -d '' f; do
  /usr/bin/codesign --force --sign - "$f" 2>/dev/null || true
done < <(find "$APP" -type f \( -name '*.dylib' -o -name 'UcaklaraBak' -o -name 'UcaklaraBakWidget' \) -print0)
if [ -d "$APP/PlugIns/UcaklaraBakWidget.appex" ]; then
  /usr/bin/codesign --force --sign - --entitlements "$ROOT/UcaklaraBakWidget.entitlements" \
    "$APP/PlugIns/UcaklaraBakWidget.appex"
fi
/usr/bin/codesign --force --sign - --entitlements "$ROOT/UcaklaraBak.entitlements" "$APP"
xcrun simctl install "$UDID" "$APP"
BUNDLE_ID="com.sakavaaz.ucaklarabakmak"

capture() {
  local name="$1"
  local screen="$2"
  local dark="${3:-0}"
  if [ "$dark" = "1" ]; then
    xcrun simctl ui "$UDID" appearance dark
  else
    xcrun simctl ui "$UDID" appearance light
  fi
  xcrun simctl terminate "$UDID" "$BUNDLE_ID" 2>/dev/null || true
  xcrun simctl launch "$UDID" "$BUNDLE_ID" \
    --environment-variables "{\"DEMO_SCREENSHOTS\":\"1\",\"DEMO_SCREEN\":\"$screen\",\"DEMO_DARK\":\"$dark\"}" \
    || xcrun simctl launch "$UDID" "$BUNDLE_ID" --args -demo "$screen"
  sleep 5
  xcrun simctl io "$UDID" screenshot "$OUT/${name}.png"
  echo "Wrote $OUT/${name}.png"
}

capture "01-search-esb-str-sample" "search" 0
capture "02-flight-detail-weather-sample" "detail" 0
capture "03-tracked-flights-sample" "tracked" 0
capture "04-search-dark-sample" "search" 1

xcrun simctl ui "$UDID" appearance light
ls -la "$OUT"

if [ -d /opt/cursor/artifacts ]; then
  cp "$OUT"/*.png /opt/cursor/artifacts/ 2>/dev/null || true
fi