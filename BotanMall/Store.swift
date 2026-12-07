import SwiftUI

enum Language: String, Codable, CaseIterable, Identifiable {
    case en, ku, ar
    var id: String { rawValue }
    var label: String { ["en": "English", "ku": "کوردی", "ar": "العربية"][rawValue]! }
    /// Folder name of the compiled translations (`ckb.lproj` is Central Kurdish / Sorani).
    var code: String { ["en": "en", "ku": "ckb", "ar": "ar"][rawValue]! }
    /// Western digits everywhere, so prices, ratings and counts read the same way.
    var locale: Locale { Locale(identifier: code + "@numbers=latn") }

    /// First launch follows the phone's language when we have it.
    static var device: Language {
        let first = Locale.preferredLanguages.first ?? "en"
        if first.hasPrefix("ckb") || first.hasPrefix("ku") { return .ku }
        return first.hasPrefix("ar") ? .ar : .en
    }
    var direction: LayoutDirection { self == .en ? .leftToRight : .rightToLeft }
}

nonisolated enum AppTab: Hashable { case home, categories, cart, account, search }

struct Order: Codable, Identifiable, Hashable {
    let id: String
    let date: Date
    let items: [CartLine]
    let total: Int
    let city: String
    let method: String
    let payment: String

    static let steps = ["Order placed", "Packed with care", "On the way", "Delivered"]

    /// Demo tracking: advances one step every two minutes after the order was placed.
    func step(at now: Date = .now) -> Int { min(Self.steps.count - 1, Int(now.timeIntervalSince(date) / 120)) }
}

struct Toast: Equatable {
    let message: LocalizedStringKey
    var showsBag = false
    let id = UUID()
}

@Observable
final class Store {
    var cart: [CartLine] { didSet { save(cart, "cart") } }
    var wishlist: [Int] { didSet { save(wishlist, "wishlist") } }
    var compare: [Int] { didSet { save(compare, "compare") } }
    var orders: [Order] { didSet { save(orders, "orders") } }
    var viewed: [Int] { didSet { save(viewed, "viewed") } }
    var language: Language { didSet { save(language, "language"); chosenLanguage = true } }
    var city: String { didSet { save(city, "city") } }
    var appearance: Appearance { didSet { save(appearance, "appearance") } }
    var recentSearches: [String] { didSet { save(recentSearches, "searches") } }
    /// False until the shopper picks a language on first launch.
    var chosenLanguage: Bool
    var coupon = ""
    var toast: Toast?
    var tab: AppTab = .home
    var paths: [AppTab: [Route]] = [:]
    var searchQuery = ""
    var showCompare = false
    var focusSearch = false

    func path(_ tab: AppTab) -> Binding<[Route]> {
        Binding { self.paths[tab, default: []] } set: { self.paths[tab] = $0 }
    }

    /// Re-tapping the current tab pops it to root, like system apps.
    var tabSelection: Binding<AppTab> {
        Binding { self.tab } set: { new in
            if new == self.tab { withAnimation { self.paths[new] = [] } }
            self.tab = new
        }
    }

    func go(_ tab: AppTab, _ routes: [Route] = []) {
        showCompare = false
        self.tab = tab
        paths[tab] = routes
    }

    func open(_ url: URL) {
        guard let link = DeepLink(url) else { return }
        if case .search(let q) = link { searchQuery = q }
        go(link.tab, link.routes)
    }

    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        func load<T: Decodable>(_ key: String, _ fallback: T) -> T {
            guard let data = defaults.data(forKey: "botan-v1-\(key)"),
                  let value = try? JSONDecoder().decode(T.self, from: data) else { return fallback }
            return value
        }
        let known = { (id: Int) in Catalog.product(id) != nil }
        cart = Shop.normalizeCart(load("cart", []))
        wishlist = load("wishlist", [Int]()).filter(known)
        compare = Array(load("compare", [Int]()).filter(known).prefix(3))
        orders = load("orders", [])
        viewed = Array(load("viewed", [Int]()).filter(known).prefix(8))
        language = load("language", Language.device)
        chosenLanguage = defaults.data(forKey: "botan-v1-language") != nil
        city = Catalog.cities.contains(load("city", "")) ? load("city", "") : "Erbil"
        appearance = load("appearance", Appearance.system)
        recentSearches = Array(load("searches", [String]()).prefix(6))
    }

    private func save<T: Encodable>(_ value: T, _ key: String) {
        defaults.set(try? JSONEncoder().encode(value), forKey: "botan-v1-\(key)")
    }

    var cartCount: Int { cart.reduce(0) { $0 + $1.qty } }
    var totals: Totals { Shop.totals(cart, coupon: coupon) }
    func qty(_ id: Int) -> Int { cart.first { $0.id == id }?.qty ?? 0 }

    func notify(_ message: LocalizedStringKey, bag: Bool = false) {
        withAnimation(.spring(duration: 0.4)) { toast = Toast(message: message, showsBag: bag) }
    }

    @discardableResult
    func add(_ id: Int, qty: Int = 1) -> Bool {
        switch Shop.add(cart, [CartLine(id: id, qty: qty)]) {
        case .success(let next):
            cart = next
            notify("\(Catalog.product(id)!.name) is in your bag.", bag: true)
            return true
        case .failure(let e):
            notify(e.message)
            return false
        }
    }

    func addSetup(_ ids: [Int]) {
        switch Shop.add(cart, ids.map { CartLine(id: $0, qty: 1) }) {
        case .success(let next):
            cart = next
            notify("Your complete setup is in your bag.", bag: true)
        case .failure(let e): notify(e.message)
        }
    }

    func setQty(_ id: Int, _ qty: Int) {
        cart = Shop.normalizeCart(cart.map { $0.id == id ? CartLine(id: id, qty: qty) : $0 })
    }

    func remove(_ id: Int) { cart.removeAll { $0.id == id } }

    func toggleWish(_ id: Int) {
        if let i = wishlist.firstIndex(of: id) { wishlist.remove(at: i) } else { wishlist.append(id) }
    }

    func toggleCompare(_ id: Int) {
        if let i = compare.firstIndex(of: id) { compare.remove(at: i) }
        else if compare.count < 3 { compare.append(id); notify("Added to compare (\(compare.count)/3).") }
        else { notify("Compare up to 3 finds. Remove one to add another.") }
    }

    func viewedProduct(_ id: Int) {
        viewed = Array(([id] + viewed.filter { $0 != id }).prefix(8))
    }

    func rememberSearch(_ query: String) {
        let q = query.trimmingCharacters(in: .whitespaces)
        guard !q.isEmpty else { return }
        recentSearches = Array(([q] + recentSearches.filter { $0.caseInsensitiveCompare(q) != .orderedSame }).prefix(6))
    }

    func placeOrder(city: String, pickup: Bool, payment: String) -> Order {
        let order = Order(id: "BM-" + String(Int(Date.now.timeIntervalSince1970 * 1000), radix: 36).uppercased(),
                          date: .now, items: cart, total: Shop.totals(cart, coupon: coupon, pickup: pickup).total,
                          city: city, method: pickup ? "Pickup" : "Delivery", payment: payment)
        orders.insert(order, at: 0)
        cart = []
        coupon = ""
        return order
    }

    func resetDemo() {
        cart = []; wishlist = []; compare = []; orders = []; viewed = []; recentSearches = []; coupon = ""
    }

    /// Localized `String` for places that cannot take a `LocalizedStringKey` (interpolations, share text).
    func tr(_ english: String) -> String {
        guard language != .en, let path = Bundle.main.path(forResource: language.code, ofType: "lproj"),
              let bundle = Bundle(path: path) else { return english }
        return bundle.localizedString(forKey: english, value: english, table: nil)
    }
}

extension ShopError {
    var message: LocalizedStringKey {
        switch self {
        case .invalid: "Choose a valid product and quantity."
        case .soldOut(let name): "\(name) is sold out right now."
        case .limited(let stock, let name): "Only \(stock) \(name) available."
        }
    }
}
