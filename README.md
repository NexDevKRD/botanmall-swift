# Botan Mall (iOS)

Native SwiftUI version of the Botan Mall web store, built with iOS 26 Liquid Glass.
Lets you try the whole shopping journey on iPhone without a backend or real payments.

Needs Xcode 26.1+ and [XcodeGen](https://github.com/yonaskolb/XcodeGen) (`brew install xcodegen`).

| Task | Command |
| --- | --- |
| Run in Simulator | `./run.sh` (other device: `SIM="iPhone 17 Pro" ./run.sh`) |
| Open in Xcode | `xcodegen generate && open BotanMall.xcodeproj` |
| Test | `xcodebuild -project BotanMall.xcodeproj -scheme BotanMall -destination 'platform=iOS Simulator,name=iPhone 17' test` |
