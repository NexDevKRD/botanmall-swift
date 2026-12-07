import Foundation

/// `botanmall://` URLs: product/4, category/tvs, deals, cart, checkout, search?q=tv, order/BM-1, wishlist, brands, info/delivery.
nonisolated enum DeepLink: Equatable {
    case product(Int), category(String), deals, cart, checkout, search(String), order(String), wishlist, brands, info(InfoPage)

    init?(_ url: URL) {
        guard url.scheme == "botanmall", let host = url.host() else { return nil }
        let arg = url.pathComponents.dropFirst().first
        switch host {
        case "product": guard let id = arg.flatMap(Int.init), Catalog.product(id) != nil else { return nil }; self = .product(id)
        case "category": guard let id = arg, Catalog.categories.contains(where: { $0.id == id }) else { return nil }; self = .category(id)
        case "deals": self = .deals
        case "cart": self = .cart
        case "checkout": self = .checkout
        case "wishlist": self = .wishlist
        case "brands": self = .brands
        case "info": guard let page = arg.flatMap(InfoPage.init) else { return nil }; self = .info(page)
        case "order": guard let id = arg else { return nil }; self = .order(id)
        case "search":
            let q = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems?.first { $0.name == "q" }?.value
            self = .search(q ?? "")
        default: return nil
        }
    }

    var tab: AppTab {
        switch self {
        case .product, .deals: .home
        case .category, .brands: .categories
        case .cart, .checkout: .cart
        case .search: .search
        case .order, .wishlist, .info: .account
        }
    }

    var routes: [Route] {
        switch self {
        case .product(let id): [.product(id)]
        case .category(let id): [.catalog(Filter(category: id), Catalog.categoryName(id))]
        case .deals: [.catalog(Filter(sale: true), "Hot deals")]
        case .checkout: [.checkout]
        case .order(let id): [.orders, .order(id)]
        case .wishlist: [.wishlist]
        case .brands: [.brands]
        case .info(let page): [.info(page)]
        case .cart, .search: []
        }
    }
}
