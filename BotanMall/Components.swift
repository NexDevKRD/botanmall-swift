import SwiftUI
import ImageIO

// MARK: Theme

extension Color {
    static let brand = Color(red: 0.027, green: 0.380, blue: 0.773)
    static let brandDeep = Color(red: 0.024, green: 0.290, blue: 0.592)
    static let sun = Color(red: 1, green: 0.875, blue: 0)
    static let canvas = Color(uiColor: .systemGroupedBackground)
    static let deal = Color(red: 0.85, green: 0.13, blue: 0.20)
}

extension String {
    /// Looks a data string (category, spec, description…) up in the string catalog.
    var loc: LocalizedStringKey { LocalizedStringKey(self) }
}

func money(_ amount: Int) -> String {
    amount.formatted(.number.locale(Locale(identifier: "en_US"))) + " IQD"
}

// MARK: Routing

nonisolated enum Route: Hashable {
    case product(Int)
    case catalog(Filter, String)
    case checkout, orders, wishlist, brands, installments
    case order(String)
    case info(InfoPage)
}

extension View {
    func routes() -> some View {
        navigationDestination(for: Route.self) { route in
            switch route {
            case .product(let id): ProductView(id: id)
            case .catalog(let filter, let title): CatalogView(filter: filter, title: title)
            case .checkout: CheckoutView()
            case .orders: OrdersView()
            case .wishlist: WishlistView()
            case .order(let id): OrderDetailView(id: id)
            case .brands: BrandsView()
            case .installments: InstallmentsView()
            case .info(let page): InfoView(page: page)
            }
        }
    }
}

// MARK: Images

/// Product photos ship as WebP in the bundle; logos live in the asset catalog.
/// Photos are downsampled off the main thread to the size they are shown at.
enum Images {
    private static let cache = NSCache<NSString, UIImage>()

    static func cached(_ name: String, maxPixel: CGFloat) -> UIImage? {
        cache.object(forKey: "\(name)@\(Int(maxPixel))" as NSString)
    }

    static func load(_ name: String, maxPixel: CGFloat) async -> UIImage? {
        if let hit = cached(name, maxPixel: maxPixel) { return hit }
        var image = UIImage(named: name)
        if image == nil, let url = Bundle.main.url(forResource: name, withExtension: "webp") {
            image = await decode(url, maxPixel: maxPixel)
        }
        if let image { cache.setObject(image, forKey: "\(name)@\(Int(maxPixel))" as NSString) }
        return image
    }

    @concurrent nonisolated private static func decode(_ url: URL, maxPixel: CGFloat) async -> UIImage? {
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil) else { return nil }
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceShouldCacheImmediately: true,
            kCGImageSourceThumbnailMaxPixelSize: maxPixel,
        ]
        return CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary).map(UIImage.init(cgImage:))
    }
}

struct BundleImage: View {
    let name: String
    var fill = false
    var maxPixel: CGFloat = 600
    @State private var image: UIImage?

    init(name: String, fill: Bool = false, maxPixel: CGFloat = 600) {
        self.name = name
        self.fill = fill
        self.maxPixel = maxPixel
        _image = State(initialValue: Images.cached(name, maxPixel: maxPixel))
    }

    var body: some View {
        ZStack {
            if let image {
                Image(uiImage: image).resizable().aspectRatio(contentMode: fill ? .fill : .fit)
                    .transition(.opacity)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .task(id: name) {
            guard image == nil else { return }
            let loaded = await Images.load(name, maxPixel: maxPixel)
            withAnimation(.easeOut(duration: 0.2)) { image = loaded }
        }
        .accessibilityHidden(true)
    }
}

/// White well that matches the white backgrounds of the product photos.
struct ProductPhoto: View {
    let name: String
    var radius: CGFloat = 22
    var padding: CGFloat = 14
    var maxPixel: CGFloat = 600

    var body: some View {
        Color.white
            .aspectRatio(1, contentMode: .fit)
            .overlay { BundleImage(name: name, maxPixel: maxPixel).padding(padding) }
            .clipShape(.rect(cornerRadius: radius))
    }
}

// MARK: Small pieces

struct Rating: View {
    let product: Product
    var body: some View {
        HStack(spacing: 3) {
            Image(systemName: "star.fill").foregroundStyle(.orange)
            Text(product.rating, format: .number.precision(.fractionLength(1))).fontWeight(.semibold)
            Text("(\(product.reviews))").foregroundStyle(.secondary)
        }
        .font(.caption)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Rated \(product.rating, specifier: "%.1f") from \(product.reviews) reviews")
    }
}

struct Price: View {
    let product: Product
    var large = false
    var body: some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(money(product.price))
                .font(large ? .title2.bold() : .subheadline.bold())
                .foregroundStyle(Color.brand)
            Text(money(product.oldPrice))
                .font(large ? .subheadline : .caption2)
                .strikethrough()
                .foregroundStyle(.secondary)
        }
        .monospacedDigit()
        .lineLimit(1)
        .minimumScaleFactor(0.8)
    }
}

struct DiscountBadge: View {
    let value: Int
    var body: some View {
        Text("−\(value)%")
            .font(.caption.bold())
            .foregroundStyle(.white)
            .padding(.horizontal, 8).padding(.vertical, 4)
            .background(Color.deal, in: .capsule)
    }
}

struct WishButton: View {
    @Environment(Store.self) private var store
    let id: Int
    var body: some View {
        let on = store.wishlist.contains(id)
        Button { store.toggleWish(id) } label: {
            Image(systemName: on ? "heart.fill" : "heart")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(on ? Color.deal : .primary)
                .symbolEffect(.bounce, value: on)
                .frame(width: 36, height: 36)
        }
        .buttonStyle(.plain)
        .glassEffect(.regular.interactive(), in: .circle)
        .sensoryFeedback(.impact(weight: .light), trigger: on)
        .accessibilityLabel(on ? "Remove from wishlist" : "Save to wishlist" as LocalizedStringKey)
    }
}

struct AddButton: View {
    @Environment(Store.self) private var store
    let product: Product
    @State private var added = 0
    var body: some View {
        Button {
            if store.add(product.id) { added += 1 }
        } label: {
            Image(systemName: product.stock == 0 ? "bag.badge.minus" : "plus")
                .font(.system(size: 16, weight: .bold))
                .foregroundStyle(.white)
                .contentTransition(.symbolEffect(.replace))
                .frame(width: 38, height: 38)
        }
        .buttonStyle(.plain)
        .glassEffect(.regular.tint(product.stock == 0 ? .gray : .brand).interactive(), in: .circle)
        .disabled(product.stock == 0)
        .sensoryFeedback(.success, trigger: added)
        .accessibilityLabel(product.stock == 0 ? "Sold out" : "Add \(product.name) to cart" as LocalizedStringKey)
    }
}

struct ProductCard: View {
    let product: Product
    var body: some View {
        NavigationLink(value: Route.product(product.id)) {
            VStack(alignment: .leading, spacing: 6) {
                ProductPhoto(name: product.image)
                    .overlay(alignment: .topLeading) { DiscountBadge(value: product.discount).padding(10) }
                    .overlay(alignment: .bottomLeading) {
                        if product.stock == 0 {
                            Text("Sold out").font(.caption2.bold()).padding(.horizontal, 8).padding(.vertical, 4)
                                .glassEffect(.regular, in: .capsule).padding(10)
                        }
                    }
                Text(product.brand.uppercased())
                    .font(.caption2.weight(.bold)).foregroundStyle(.secondary).padding(.top, 4)
                Text(product.name)
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(2, reservesSpace: true)
                    .multilineTextAlignment(.leading)
                Rating(product: product)
                Price(product: product).padding(.trailing, 44)
            }
            .contentShape(.rect)
            .accessibilityElement(children: .combine)
        }
        .buttonStyle(.plain)
        .overlay(alignment: .topTrailing) { WishButton(id: product.id).padding(8) }
        .overlay(alignment: .bottomTrailing) { AddButton(product: product) }
        .contextMenu { QuickActions(product: product) } preview: { QuickView(product: product) }
    }
}

/// Long-press menu on any product card: the app's quick view.
struct QuickActions: View {
    @Environment(Store.self) private var store
    let product: Product
    var body: some View {
        Button("Add to cart", systemImage: "bag.badge.plus") { store.add(product.id) }
            .disabled(product.stock == 0)
        Button(store.wishlist.contains(product.id) ? "Remove from wishlist" : "Save to wishlist" as LocalizedStringKey,
               systemImage: store.wishlist.contains(product.id) ? "heart.slash" : "heart") { store.toggleWish(product.id) }
        Button(store.compare.contains(product.id) ? "Remove from compare" : "Compare" as LocalizedStringKey,
               systemImage: "square.split.2x1") { store.toggleCompare(product.id) }
        ShareLink(item: "\(product.name) · \(money(product.price)) at Botan Mall")
    }
}

struct QuickView: View {
    let product: Product
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ProductPhoto(name: product.image, radius: 22, padding: 22, maxPixel: 600)
                .overlay(alignment: .topLeading) { DiscountBadge(value: product.discount).padding(12) }
            Text(product.brand.uppercased()).font(.caption.weight(.heavy)).foregroundStyle(Color.brand)
            Text(product.name).font(.headline)
            Rating(product: product)
            Price(product: product, large: true)
            ForEach(product.specs.prefix(3), id: \.key) { s in
                LabeledContent { Text(s.value.loc) } label: { Text(s.key.loc) }.font(.caption)
            }
        }
        .padding(16)
        .frame(width: 320)
    }
}

/// Delivery city, changeable from anywhere it is shown.
struct CityMenu: View {
    @Environment(Store.self) private var store
    var body: some View {
        @Bindable var store = store
        Menu {
            Picker("Delivery city", selection: $store.city) {
                ForEach(Catalog.cities, id: \.self) { Text($0.loc).tag($0) }
            }
        } label: {
            HStack(spacing: 4) {
                Label("Delivering to \(store.tr(store.city))", systemImage: "location.fill")
                Image(systemName: "chevron.down").font(.caption2.bold())
            }
        }
        .accessibilityLabel("Delivery city, \(store.tr(store.city))")
    }
}

struct ProductGrid: View {
    let products: [Product]
    var body: some View {
        LazyVGrid(columns: [GridItem(.flexible(), spacing: 14), GridItem(.flexible(), spacing: 14)], spacing: 22) {
            ForEach(products) { ProductCard(product: $0) }
        }
    }
}

struct SectionHeader: View {
    let title: String
    var subtitle: String? = nil
    var route: Route? = nil

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title.loc).font(.title3.bold())
                if let subtitle { Text(subtitle.loc).font(.subheadline).foregroundStyle(.secondary) }
            }
            Spacer()
            if let route {
                NavigationLink(value: route) {
                    HStack(spacing: 2) { Text("See all"); Image(systemName: "chevron.forward") }
                        .font(.subheadline.weight(.semibold))
                }
                .tint(.brand)
            }
        }
    }
}

struct Chip: View {
    let label: String
    var symbol: String? = nil
    let selected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                if let symbol { Image(systemName: symbol) }
                Text(label.loc)
            }
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(selected ? .white : .primary)
            .padding(.horizontal, 14).padding(.vertical, 9)
        }
        .buttonStyle(.plain)
        .glassEffect(selected ? .regular.tint(.brand).interactive() : .regular.interactive(), in: .capsule)
        .sensoryFeedback(.selection, trigger: selected)
    }
}

struct PaymentBadge: View {
    let payment: Payment
    var body: some View {
        Group {
            if let logo = payment.logo {
                BundleImage(name: logo).frame(height: 18)
            } else {
                Label("Cash", systemImage: "banknote").font(.caption.bold()).foregroundStyle(.black)
            }
        }
        .frame(width: 64, height: 34)
        .background(.white, in: .rect(cornerRadius: 10))
        .overlay(RoundedRectangle(cornerRadius: 10).stroke(.black.opacity(0.08)))
        .accessibilityLabel(payment.name)
    }
}

struct PaymentStrip: View {
    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) { ForEach(Catalog.payments) { PaymentBadge(payment: $0) } }
        }
    }
}

/// Time left until midnight, ticking every second.
struct Countdown: View {
    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            let end = Calendar.current.startOfDay(for: context.date).addingTimeInterval(86_400)
            let s = Int(end.timeIntervalSince(context.date))
            Text(String(format: "%02d:%02d:%02d", s / 3600, s / 60 % 60, s % 60))
                .monospacedDigit()
                .contentTransition(.numericText(countsDown: true))
                .animation(.default, value: s)
        }
    }
}

struct ToastView: View {
    @Environment(Store.self) private var store
    var body: some View {
        if let toast = store.toast {
            HStack(spacing: 10) {
                Image(systemName: "checkmark.circle.fill").foregroundStyle(.green).font(.title3)
                Text(toast.message).font(.subheadline.weight(.semibold)).lineLimit(2)
                if toast.showsBag {
                    Button("View bag") {
                        store.tab = .cart
                        store.toast = nil
                    }
                    .font(.subheadline.bold())
                    .buttonStyle(.glassProminent)
                    .tint(.brand)
                }
            }
            .padding(.leading, 16).padding(.trailing, toast.showsBag ? 6 : 16).padding(.vertical, 8)
            .frame(minHeight: 52)
            .glassEffect(.regular, in: .capsule)
            .padding(.horizontal, 16)
            .transition(.move(edge: .top).combined(with: .opacity))
            .onTapGesture { withAnimation { store.toast = nil } }
            .task(id: toast.id) {
                try? await Task.sleep(for: .seconds(3.2))
                withAnimation(.spring(duration: 0.4)) { if store.toast?.id == toast.id { store.toast = nil } }
            }
            .accessibilityAddTraits(.isStaticText)
        }
    }
}

/// A brand's logo image, or a coloured wordmark for brands without one.
struct BrandLogo: View {
    let brand: String
    private static let images: Set = ["Samsung", "Apple", "Sony", "LG", "Dyson", "Philips", "DeLonghi", "ASUS"]
    private static let wordmarks: [String: Color] = [
        "Hisense": Color(red: 0, green: 0.667, blue: 0.651),
        "Fakir": Color(red: 0.89, green: 0.024, blue: 0.075),
    ]

    var body: some View {
        if Self.images.contains(brand) {
            BundleImage(name: "brand-\(brand.lowercased())")
        } else {
            Text(verbatim: brand == "Fakir" ? "FAKIR" : brand)
                .font(.system(size: 22, weight: .heavy, design: brand == "Fakir" ? .default : .rounded))
                .italic(brand == "Fakir")
                .foregroundStyle(Self.wordmarks[brand] ?? .black)
                .lineLimit(1).minimumScaleFactor(0.5)
                .environment(\.layoutDirection, .leftToRight)
        }
    }
}
