import Foundation

nonisolated struct CartLine: Codable, Hashable {
    let id: Int
    var qty: Int
}

nonisolated struct Totals: Equatable {
    var subtotal = 0, savings = 0, delivery = 0, total = 0
}

nonisolated enum Sort: String, CaseIterable, Identifiable {
    case featured = "Featured", priceLow = "Price: low to high", priceHigh = "Price: high to low"
    case rating = "Top rated", newest = "Newest"
    var id: String { rawValue }
}

nonisolated struct Filter: Hashable {
    var category = "all"
    var query = ""
    var brands: Set<String> = []
    var maxPrice = 2_500_000
    var inStock = false
    var sale = false
    var sort = Sort.featured
}

/// Pure shop rules, ported from the web app's shop.js.
nonisolated enum Shop {
    static let freeDeliveryAt = 100_000
    static let deliveryFee = 5_000

    // Extra words shoppers type per category, incl. Arabic and Kurdish.
    static let categoryTerms: [String: String] = [
        "phones": "phone mobile smartphone tablet ipad iphone galaxy موبايل هاتف جوال ايفون تابلت مۆبایل تەلەفۆن",
        "tvs": "tv television screen speaker audio headphones earbuds headset sound تلفزيون شاشه سماعات تەلەفزیۆن",
        "appliances": "fridge refrigerator washer washing machine vacuum cleaner ثلاجه غساله مكنسه سەلاجە",
        "kitchen": "coffee espresso kettle blender fryer cooking قهوه مطبخ قاوە چێشتخانە",
        "laptops": "laptop notebook computer pc macbook لابتوب حاسوب كمبيوتر لاپتۆپ کۆمپیوتەر",
        "gaming": "gaming game games console playstation ps5 xbox nintendo controller العاب بلايستيشن یاری",
        "air": "air conditioner ac heater fan cooling heating مكيف سخان مبردە",
        "personal": "hair dryer styler shaver beauty care سشوار",
    ]

    static func normalize(_ text: String) -> String {
        text.lowercased()
            .folding(options: .diacriticInsensitive, locale: nil)
            .replacingOccurrences(of: "[أإآ]", with: "ا", options: .regularExpression)
            .replacingOccurrences(of: "ى", with: "ي")
            .replacingOccurrences(of: "ة", with: "ه")
    }

    static func tokens(_ text: String) -> [String] {
        text.split { !$0.isLetter && !$0.isNumber }.map(String.init)
    }

    /// Levenshtein distance that bails out once it exceeds `max`.
    static func distance(_ a: String, _ b: String, max: Int) -> Int {
        let a = Array(a), b = Array(b)
        if abs(a.count - b.count) > max { return max + 1 }
        if a.isEmpty || b.isEmpty { return Swift.max(a.count, b.count) }
        var prev = Array(0...b.count)
        for i in 1...a.count {
            var row = [i]
            for j in 1...b.count {
                row.append(Swift.min(prev[j] + 1, row[j - 1] + 1, prev[j - 1] + (a[i - 1] == b[j - 1] ? 0 : 1)))
            }
            if row.min()! > max { return max + 1 }
            prev = row
        }
        return prev[b.count]
    }

    private struct Entry { let name, tags, all: String; let tokens: [String] }

    private static let index: [Int: Entry] = Dictionary(uniqueKeysWithValues: Catalog.products.map { p in
        let name = normalize(p.name)
        let tags = normalize("\(p.brand) \(p.categoryName) \(categoryTerms[p.category] ?? "")")
        let all = "\(name) \(tags) \(normalize(p.description))"
        var toks = tokens(all)
        // Joined neighbours let "airfryer" match "air fryer".
        toks += zip(toks, toks.dropFirst()).map { $0 + $1 }
        return (p.id, Entry(name: name, tags: tags, all: all, tokens: toks))
    })

    // Score one query word: name > brand/category > description > typo match.
    private static func wordScore(_ e: Entry, _ word: String) -> Double {
        if e.name.contains(word) { return 4 }
        if e.tags.contains(word) { return 3 }
        if e.all.contains(word) { return 1 }
        let maxEdits = word.count >= 7 ? 2 : word.count >= 4 ? 1 : 0
        if maxEdits == 0 { return 0 }
        let hit = e.tokens.contains { t in
            distance(word, t, max: maxEdits) <= maxEdits
                || (t.count > word.count && distance(word, String(t.prefix(word.count)), max: maxEdits) <= maxEdits)
        }
        return hit ? 0.5 : 0
    }

    static func searchScore(_ p: Product, _ query: String) -> Double {
        let words = normalize(query).split(separator: " ").map(String.init)
        if words.isEmpty { return 1 }
        guard let e = index[p.id] else { return 0 }
        var total = 0.0
        for w in words {
            let s = wordScore(e, w)
            if s == 0 { return 0 }
            total += s
        }
        return total
    }

    static func matchCategories(_ query: String) -> [Category] {
        let q = normalize(query).trimmingCharacters(in: .whitespaces)
        if q.count < 2 { return [] }
        let words = q.split(separator: " ").map(String.init)
        return Catalog.categories.filter { c in
            normalize("\(c.name) \(categoryTerms[c.id] ?? "")").split(separator: " ")
                .contains { $0.hasPrefix(q) || words.contains(String($0)) }
        }
    }

    static func matchBrands(_ query: String) -> [String] {
        let q = normalize(query).trimmingCharacters(in: .whitespaces)
        if q.count < 2 { return [] }
        return Catalog.allBrands.filter { normalize($0).hasPrefix(q) || q.split(separator: " ").contains(Substring(normalize($0))) }
    }

    /// Every word shoppers can see: product names, brands, categories.
    private static let vocabulary: [String] = Array(Set(Catalog.products.flatMap { p in
        tokens(normalize("\(p.name) \(p.brand) \(p.categoryName)")).filter { $0.count >= 3 && $0.allSatisfy(\.isLetter) }
    })).sorted()

    /// "Did you mean" for a query with no exact word match: each word swapped for its closest known word.
    static func suggestion(for query: String) -> String? {
        let words = normalize(query).split(separator: " ").map(String.init)
        guard !words.isEmpty else { return nil }
        var changed = false
        let fixed = words.map { w -> String in
            if w.count < 3 || vocabulary.contains(w) { return w }
            let best = vocabulary.map { ($0, distance(w, $0, max: 3)) }.filter { $0.1 <= 3 }.min { $0.1 < $1.1 }
            if let best { changed = true; return best.0 }
            return w
        }
        return changed ? fixed.joined(separator: " ") : nil
    }

    static func filter(_ f: Filter) -> [Product] {
        let scores = Dictionary(uniqueKeysWithValues: Catalog.products.map { ($0.id, searchScore($0, f.query)) })
        var list = Catalog.products.filter { (p: Product) -> Bool in
            if f.category != "all" && p.category != f.category { return false }
            if scores[p.id, default: 0] <= 0 { return false }
            if !f.brands.isEmpty && !f.brands.contains(p.brand) { return false }
            if p.price > f.maxPrice { return false }
            if f.inStock && p.stock == 0 { return false }
            return !f.sale || Double(p.oldPrice - p.price) >= 0.2 * Double(p.oldPrice)
        }
        switch f.sort {
        case .featured where !f.query.trimmingCharacters(in: .whitespaces).isEmpty:
            list.sort { scores[$0.id, default: 0] > scores[$1.id, default: 0] }
        case .priceLow: list.sort { $0.price < $1.price }
        case .priceHigh: list.sort { $0.price > $1.price }
        case .rating: list.sort { $0.rating > $1.rating }
        case .newest: list.sort { $0.id > $1.id }
        default: break
        }
        return list
    }

    // MARK: Cart

    static func normalizeCart(_ cart: [CartLine]) -> [CartLine] {
        var order: [Int] = [], merged: [Int: Int] = [:]
        for row in cart {
            guard let p = Catalog.product(row.id), p.stock > 0, row.qty > 0 else { continue }
            if merged[p.id] == nil { order.append(p.id) }
            merged[p.id] = min(p.stock, merged[p.id, default: 0] + row.qty)
        }
        return order.map { CartLine(id: $0, qty: merged[$0]!) }
    }

    static func totals(_ cart: [CartLine], coupon: String = "", pickup: Bool = false) -> Totals {
        let subtotal = normalizeCart(cart).reduce(0) { $0 + Catalog.product($1.id)!.price * $1.qty }
        let savings = couponValid(coupon) ? min(50_000, Int((Double(subtotal) / 10).rounded())) : 0
        let delivery = pickup || subtotal == 0 || subtotal >= freeDeliveryAt ? 0 : deliveryFee
        return Totals(subtotal: subtotal, savings: savings, delivery: delivery, total: subtotal - savings + delivery)
    }

    static func couponValid(_ code: String) -> Bool {
        code.trimmingCharacters(in: .whitespaces).uppercased() == "BOTAN10"
    }

    static func add(_ cart: [CartLine], _ additions: [CartLine]) -> Result<[CartLine], ShopError> {
        var next = normalizeCart(cart)
        for row in additions {
            guard let p = Catalog.product(row.id), row.qty >= 1 else { return .failure(.invalid) }
            let i = next.firstIndex { $0.id == row.id }
            let qty = (i.map { next[$0].qty } ?? 0) + row.qty
            if qty > p.stock {
                return .failure(p.stock == 0 ? .soldOut(p.name) : .limited(p.stock, p.name))
            }
            if let i { next[i].qty = qty } else { next.append(CartLine(id: row.id, qty: qty)) }
        }
        return .success(next)
    }
}

nonisolated enum ShopError: Error, Equatable {
    case invalid, soldOut(String), limited(Int, String)
}
