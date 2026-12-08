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
- Home page: hero, web-style campaign banners that scroll on their own (home, Hisense TV, Hisense, coffee, Fakir, installments), "pick up where you left off", deals that rotate on their own with a countdown, product finder (category + budget), picks, shop-the-setup, brands
- Smart search: typos (`samsng`), synonyms (`television`), Arabic and Kurdish (`موبايل`), "did you mean", instant results
- Search tab: recent and trending searches, shop by category, top deals; sticky sort and quick filters; grid or list
- Quick view: long-press any product to preview it and add to cart, save, compare or share
- Brands page, help pages (delivery, returns, contact form, privacy, terms), installment calculator
- Delivery city picker, saved and used at checkout
- 38 products (more Hisense and Fakir), 8 categories, filters, sorting, compare up to 3 products
- Cart with coupon **BOTAN10**, free delivery progress, demo checkout, order tracking
- Full Kurdish (Sorani) translation, plus English and some Arabic; right-to-left layout; language picker on first launch
- Light/dark toggle on Home, or System/Light/Dark in Account › Appearance
- Animated web-style logo and hero: Ken Burns photo, parallax, rotating store perks
- Haptics, Reduce Motion, Dynamic Type, VoiceOver labels
- Deep links: `botanmall://product/4`, `category/tvs`, `deals`, `cart`, `checkout`, `search?q=tv`, `order/BM-…`, `wishlist`, `brands`, `info/delivery`
- Tap the current tab again to go back to its first screen
- Debug builds: `-open botanmall://product/4` opens a screen, `-homeY 1500` scrolls Home (for screenshots)

## Layout

| Path | What |
| --- | --- |
| `BotanMall/Catalog.swift` | Products, categories, setups, payments (sample data) |
| `BotanMall/Shop.swift` | Search, filters, cart rules (ported from the web `shop.js`) |
| `BotanMall/Store.swift` | App state and navigation, saved to UserDefaults, strings for each language |
| `BotanMall/DeepLink.swift` | `botanmall://` URL parsing |
| `BotanMall/SearchView.swift` | Search tab and list-style result row |
| `BotanMall/Brand.swift` | Logo shapes (from the web SVG) and appearance setting |
| `BotanMall/InfoViews.swift` | Brands, help pages, installment calculator |
| `BotanMall/Localizable.xcstrings` | All translations (Kurdish `ckb`, Arabic `ar`) |
| `BotanMall/*View*.swift` | Screens |
| `BotanMallTests/` | Shop rule, store and deep link tests |

All prices and stock are sample data. Nothing is sent anywhere.
