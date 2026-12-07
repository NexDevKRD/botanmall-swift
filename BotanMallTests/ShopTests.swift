import Foundation
import Testing
@testable import BotanMall

@MainActor
struct ShopTests {
    @Test func searchToleratesTyposSynonymsAndArabic() {
        #expect(Shop.filter(Filter(query: "samsng")).contains { $0.brand == "Samsung" })
        #expect(Shop.filter(Filter(query: "television")).allSatisfy { $0.category == "tvs" })
        #expect(Shop.filter(Filter(query: "موبايل")).contains { $0.id == 4 })
        #expect(Shop.filter(Filter(query: "airfryer")).contains { $0.id == 10 })
        #expect(Shop.filter(Filter(query: "zzqqxx")).isEmpty)
    }

    @Test func suggestsCorrectionsForTypos() {
        #expect(Shop.suggestion(for: "samsng") == "samsung")
        #expect(Shop.suggestion(for: "samsung") == nil)
        #expect(Shop.matchBrands("dys") == ["Dyson"])
    }

    @Test func totalsApplyCouponCapAndDelivery() {
        #expect(Shop.totals([CartLine(id: 16, qty: 1)]) == Totals(subtotal: 49000, savings: 0, delivery: 5000, total: 54000))
        #expect(Shop.totals([CartLine(id: 16, qty: 1)], pickup: true).delivery == 0)
        let big = Shop.totals([CartLine(id: 7, qty: 1)], coupon: " botan10 ")
        #expect(big.savings == 50000 && big.delivery == 0 && big.total == 1_849_000)
    }

    @Test func cartRespectsStock() {
        #expect(throws: ShopError.self) { try Shop.add([], [CartLine(id: 31, qty: 1)]).get() }
        #expect(Shop.normalizeCart([CartLine(id: 1, qty: 3), CartLine(id: 1, qty: 99), CartLine(id: 999, qty: 1)])
            == [CartLine(id: 1, qty: Catalog.product(1)!.stock)])
    }

    @Test func storePersistsCart() {
        let defaults = UserDefaults(suiteName: "botan-tests")!
        defaults.removePersistentDomain(forName: "botan-tests")
        Store(defaults: defaults).add(4, qty: 2)
        #expect(Store(defaults: defaults).cart == [CartLine(id: 4, qty: 2)])
    }

    @Test func recentSearchesDedupeAndCap() {
        let defaults = UserDefaults(suiteName: "botan-tests-search")!
        defaults.removePersistentDomain(forName: "botan-tests-search")
        let store = Store(defaults: defaults)
        for q in ["tv", "phone", "TV ", "", "a", "b", "c", "d", "e"] { store.rememberSearch(q) }
        #expect(store.recentSearches == ["e", "d", "c", "b", "a", "TV"])
        store.city = "Duhok"
        #expect(Store(defaults: defaults).city == "Duhok")
    }
}

@MainActor
struct DeepLinkTests {
    @Test func parsesKnownLinks() {
        #expect(DeepLink(URL(string: "botanmall://product/4")!) == .product(4))
        #expect(DeepLink(URL(string: "botanmall://category/tvs")!)?.tab == .categories)
        #expect(DeepLink(URL(string: "botanmall://search?q=tv")!) == .search("tv"))
        #expect(DeepLink(URL(string: "botanmall://order/BM-1")!)?.routes == [.orders, .order("BM-1")])
        #expect(DeepLink(URL(string: "botanmall://info/delivery")!)?.routes == [.info(.delivery)])
        #expect(DeepLink(URL(string: "botanmall://brands")!)?.tab == .categories)
    }

    @Test func rejectsUnknownLinks() {
        #expect(DeepLink(URL(string: "botanmall://product/999")!) == nil)
        #expect(DeepLink(URL(string: "https://product/4")!) == nil)
        #expect(DeepLink(URL(string: "botanmall://nope")!) == nil)
        #expect(DeepLink(URL(string: "botanmall://info/secret")!) == nil)
    }
}
