#!/bin/zsh
# Build Botan Mall and launch it in the iOS Simulator.
set -e
cd "${0:A:h}"
SIM="${SIM:-iPhone 17}"
xcodegen generate -q
UDID=$(xcrun simctl list devices available | grep -m1 "$SIM (" | grep -oE '[0-9A-F-]{36}')
[ -z "$UDID" ] && { echo "No simulator matching '$SIM'. Set SIM=\"<device name>\"."; exit 1; }
xcodebuild -project BotanMall.xcodeproj -scheme BotanMall -destination "id=$UDID" -derivedDataPath build build -quiet
xcrun simctl boot "$UDID" 2>/dev/null || true
open -a Simulator
xcrun simctl bootstatus "$UDID" -b >/dev/null
xcrun simctl install "$UDID" build/Build/Products/Debug-iphonesimulator/BotanMall.app
xcrun simctl launch --terminate-running-process "$UDID" com.botanmall.app
