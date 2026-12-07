# Botan Mall (iOS)

Native SwiftUI version of the Botan Mall web store, built with iOS 26 Liquid Glass.
Lets you try the whole shopping journey on iPhone without a backend or real payments.

Needs Xcode 26.1+ and [XcodeGen](https://github.com/yonaskolb/XcodeGen) (`brew install xcodegen`).

| Task | Command |
| --- | --- |
| Run in Simulator | `./run.sh` (other device: `SIM="iPhone 17 Pro" ./run.sh`) |
| Open in Xcode | `xcodegen generate && open BotanMall.xcodeproj` |
| Test | `xcodebuild -project BotanMall.xcodeproj -scheme BotanMall -destination 'platform=iOS Simulator,name=iPhone 17' test` |

## Features

- Liquid Glass tab bar that shrinks as you scroll, a search tab, glass buttons, chips and toasts
- Big search bar on Home; "Buy it again" on past orders
- Home page: hero, swipeable promo banners, "pick up where you left off", deals that rotate on their own with a countdown, product finder (category + budget), picks, shop-the-setup, brands
- Smart search: typos (`samsng`), synonyms (`television`), Arabic and Kurdish (`موبايل`), "did you mean", instant results
- Search tab: recent and trending searches, shop by category, top deals; sticky sort and quick filters; grid or list
- Quick view: long-press any product to preview it and add to cart, save, compare or share
- Brands page, help pages (delivery, returns, contact form, privacy, terms), installment calculator
- Delivery city picker, saved and used at checkout
- 32 products, 8 categories, filters, sorting, compare up to 3 products
