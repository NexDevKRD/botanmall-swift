import SwiftUI

struct HomeView: View {
    @Environment(Store.self) private var store
    @State private var position = ScrollPosition(edge: .top)
    @State private var scrolled = false

    var body: some View {
        ScrollView {
            VStack(spacing: 32) {
                Hero()
                VStack(spacing: 32) {
                    PromoCarousel()
                    SearchPill()
                    CategoryRail()
                    RecentlyViewed(title: "Pick up where you left off")
                    Deals()
                    ProductFinder()
                    Picks()
                    Setups()
                    BrandRail()
                    Benefits()
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Pay how you like").font(.headline)
                        PaymentStrip()
                    }
                    Text("Preview store · sample prices and stock · no real orders or payments.")
                        .font(.caption).foregroundStyle(.secondary).multilineTextAlignment(.center)
                }
                .padding(.horizontal, 16)
            }
            .padding(.bottom, 24)
        }
        .scrollPosition($position)
        .onScrollGeometryChange(for: Bool.self) { $0.contentOffset.y + $0.contentInsets.top > 420 } action: { _, new in
            withAnimation(.easeInOut(duration: 0.25)) { scrolled = new }
        }
        // Once the hero is gone, frost the top so content never collides with the status bar and toolbar.
        .overlay(alignment: .top) {
            if scrolled {
                Rectangle().fill(.regularMaterial)
                    .mask(LinearGradient(stops: [.init(color: .black, location: 0), .init(color: .black, location: 0.6),
                                                 .init(color: .clear, location: 1)], startPoint: .top, endPoint: .bottom))
                    .frame(height: 140)
                    .ignoresSafeArea()
                    .allowsHitTesting(false)
                    .transition(.opacity)
            }
        }
        .ignoresSafeArea(edges: .top)
        .background(Color.canvas)
        #if DEBUG
        // `-homeY 1500` launch argument scrolls Home for screenshots.
        .task {
            let y = UserDefaults.standard.double(forKey: "homeY")
            guard y > 0 else { return }
            try? await Task.sleep(for: .seconds(1.2))
            position.scrollTo(y: y)
        }
        #endif
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                BotanLogo(size: 26).padding(.horizontal, 10)
            }
            .sharedBackgroundVisibility(.visible)
            ToolbarItem(placement: .topBarTrailing) { ThemeToggle() }
            ToolbarItem(placement: .topBarTrailing) {
                NavigationLink(value: Route.wishlist) {
                    Image(systemName: store.wishlist.isEmpty ? "heart" : "heart.fill")
                }
                .badge(store.wishlist.count)
                .accessibilityLabel("Wishlist")
            }
        }
    }
}

// MARK: Hero

private struct Hero: View {
    @Environment(Store.self) private var store
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorScheme) private var scheme
    @State private var shown = false
    @State private var drift = false
    private let height: CGFloat = 480

    var body: some View {
        ZStack(alignment: .bottom) {
            photo
            VStack(alignment: .leading, spacing: 14) {
                bubbles
                card
            }
            .padding(16)
        }
        .onAppear {
            guard !shown else { return }
            withAnimation(reduceMotion ? nil : .spring(duration: 0.8, bounce: 0.3)) { shown = true }
            if !reduceMotion { drift = true }
        }
    }

    /// Photo with a slow Ken Burns drift, parallax on scroll, a stretch on pull-down,
    /// and a fade into the page so the text below stays easy to read.
    private var photo: some View {
        Color.clear
            .frame(height: height)
            .overlay {
                BundleImage(name: "home-banner", fill: true, maxPixel: 1440)
                    .scaleEffect(drift ? 1.12 : 1.0, anchor: .center)
                    .animation(.easeInOut(duration: 14).repeatForever(), value: drift)
            }
            .clipped()
            .overlay(alignment: .top) {
                LinearGradient(colors: [.black.opacity(0.45), .clear], startPoint: .top, endPoint: .bottom).frame(height: 160)
            }
            .overlay(alignment: .bottom) {
                LinearGradient(colors: [.clear, Color.canvas.opacity(scheme == .dark ? 0.9 : 0.7)], startPoint: .top, endPoint: .bottom)
                    .frame(height: 260)
            }
            .visualEffect { content, geo in
                let y = geo.frame(in: .scrollView(axis: .vertical)).minY
                return content
                    .scaleEffect(y > 0 ? 1 + y / 400 : 1, anchor: .bottom)
                    .offset(y: y < 0 ? -y * 0.45 : 0)
            }
            .accessibilityHidden(true)
    }

    private var bubbles: some View {
        GlassEffectContainer(spacing: 18) {
            HStack(spacing: 14) {
                ForEach(Array([1, 4, 2].enumerated()), id: \.offset) { i, id in
                    let p = Catalog.product(id)!
                    NavigationLink(value: Route.product(id)) {
                        BundleImage(name: p.image).padding(12).frame(width: 74, height: 74)
                    }
                    .buttonStyle(.plain)
                    .glassEffect(.clear.interactive(), in: .circle)
                    .scaleEffect(shown ? 1 : 0.4)
                    .opacity(shown ? 1 : 0)
                    .animation(.spring(duration: 0.6, bounce: 0.5).delay(0.25 + Double(i) * 0.12), value: shown)
                    .offset(y: drift ? -8 : 6)
                    .animation(.easeInOut(duration: 2.4 + Double(i) * 0.5).repeatForever(), value: drift)
                    .accessibilityLabel(p.name)
                }
            }
        }
        .padding(.bottom, 4)
    }

    private var card: some View {
        VStack(alignment: .leading, spacing: 10) {
            CityMenu()
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.primary.opacity(0.8))
            Text("A little more for your everyday.")
                .font(.largeTitle.weight(.heavy))
                .fixedSize(horizontal: false, vertical: true)
            PerkTicker()
            HStack(spacing: 10) {
                NavigationLink(value: Route.catalog(Filter(), "Explore the store")) {
                    Text("Shop now").frame(maxWidth: .infinity)
                }
                .buttonStyle(.glassProminent)
                .tint(.brand)
                NavigationLink(value: Route.catalog(Filter(sale: true), "Hot deals")) {
                    Label("Hot deals", systemImage: "bolt.fill")
                        .symbolEffect(.bounce, options: .repeat(.periodic(delay: 3)), isActive: !reduceMotion)
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.glass)
            }
            .controlSize(.large)
            .fontWeight(.bold)
            .lineLimit(1)
            .minimumScaleFactor(0.8)
            .padding(.top, 4)
        }
        .padding(20)
        .glassEffect(.regular, in: .rect(cornerRadius: 30))
        .offset(y: shown ? 0 : 40)
        .opacity(shown ? 1 : 0)
    }
}

/// One store promise at a time, sliding up every few seconds.
private struct PerkTicker: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var index = 0
    private let perks: [(String, String)] = [
        ("shippingbox.fill", "Free delivery on orders over 100,000 IQD"),
        ("creditcard.fill", "Pay with FIB, Qi, ZainCash or cash"),
        ("arrow.uturn.backward.circle.fill", "7-day returns, 1-year warranty"),
        ("storefront.fill", "Pick up in store for free"),
    ]

    var body: some View {
        let perk = perks[index]
        ZStack(alignment: .leading) {
            Label { Text(perk.1.loc) } icon: { Image(systemName: perk.0).foregroundStyle(Color.brand) }
                .font(.subheadline.weight(.medium))
                .foregroundStyle(.primary.opacity(0.85))
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .id(index)
                .transition(.asymmetric(insertion: .move(edge: .bottom).combined(with: .opacity),
                                        removal: .move(edge: .top).combined(with: .opacity)))
        }
        .frame(maxWidth: .infinity, minHeight: 24, alignment: .leading)
        .clipped()
        .task {
                guard !reduceMotion else { return }
                while !Task.isCancelled {
                    try? await Task.sleep(for: .seconds(3))
                    withAnimation(.spring(duration: 0.5)) { index = (index + 1) % perks.count }
                }
            }
    }
}

/// Big swipeable banners, like the top of the big store apps. Auto-advances unless touched.
private struct PromoCarousel: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var phase
    @State private var current: Int? = 0
    @State private var touching = false

    private struct Slide {
        let kicker, title, subtitle, cta, image: String
        let colors: [Color]
        var dark = false          // dark text on a light background
        var photo = false         // image fills the card instead of sitting in a circle
        var brand: String? = nil  // wordmark badge
        let route: Route
    }

    // Same campaigns as the web hero, plus the Hisense and Fakir brand shops.
    private let slides: [Slide] = [
        Slide(kicker: "A little more home.", title: "Make home feel better.", subtitle: "Little upgrades. Big comfort.",
              cta: "Discover home", image: "living-room", colors: [Color(red: 0.933, green: 0.918, blue: 0.898)],
              dark: true, photo: true, route: .catalog(Filter(category: "appliances"), "Home appliances")),
        Slide(kicker: "Movie nights, upgraded.", title: "Stay in. Get carried away.", subtitle: "Save up to 25% on TV & audio.",
              cta: "Find your screen", image: "tv", colors: [Color(red: 0.027, green: 0.341, blue: 0.729), .brandDeep],
              brand: "Hisense", route: .catalog(Filter(category: "tvs"), "TV & audio")),
        Slide(kicker: "Hisense", title: "Bigger screens. Cooler rooms.", subtitle: "TVs, fridges and air conditioners from Hisense",
              cta: "Shop Hisense", image: "fridge-silver", colors: [Color(red: 0, green: 0.62, blue: 0.6), Color(red: 0, green: 0.36, blue: 0.38)],
              brand: "Hisense", route: .catalog(Filter(brands: ["Hisense"]), "Hisense")),
        Slide(kicker: "Brew a better day.", title: "Good mornings start here.", subtitle: "Café coffee at home.",
              cta: "Shop coffee", image: "coffee", colors: [Color(red: 0.933, green: 0.906, blue: 0.847)],
              dark: true, route: .catalog(Filter(category: "kitchen"), "Kitchen & coffee")),
        Slide(kicker: "Fakir", title: "Small helpers. Big difference.", subtitle: "Kettles, irons and blenders from 39,000 IQD",
              cta: "Shop Fakir", image: "kettle", colors: [Color(red: 0.89, green: 0.1, blue: 0.14), Color(red: 0.55, green: 0.03, blue: 0.08)],
              brand: "Fakir", route: .catalog(Filter(brands: ["Fakir"]), "Fakir")),
        Slide(kicker: "Installments", title: "10 easy monthly installments.", subtitle: "Pay with FIB, Qi, ZainCash or cash",
              cta: "How it works", image: "phone", colors: [.sun, Color(red: 1, green: 0.78, blue: 0)],
              dark: true, route: .installments),
    ]

    var body: some View {
        VStack(spacing: 10) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(slides.indices, id: \.self) { i in
                        banner(slides[i])
                            .containerRelativeFrame(.horizontal)
                            .scrollTransition(axis: .horizontal) { content, phase in
                                content.scaleEffect(phase.isIdentity ? 1 : 0.94).opacity(phase.isIdentity ? 1 : 0.7)
                            }
                            .id(i)
                    }
                }
                .scrollTargetLayout()
            }
            .scrollTargetBehavior(.viewAligned)
            .scrollPosition(id: $current)
            .onScrollPhaseChange { _, new in touching = new != .idle }
            .task(id: touching) {
                while !Task.isCancelled && !touching && !reduceMotion {
                    try? await Task.sleep(for: .seconds(4.5))
                    guard !Task.isCancelled, !touching, phase == .active else { continue }
                    withAnimation(.smooth(duration: 0.6)) { current = ((current ?? 0) + 1) % slides.count }
                }
            }

            HStack(spacing: 6) {
                ForEach(slides.indices, id: \.self) { i in
                    Capsule().fill(i == (current ?? 0) ? Color.brand : Color.secondary.opacity(0.35))
                        .frame(width: i == (current ?? 0) ? 22 : 7, height: 7)
                }
            }
            .animation(.snappy, value: current)
            .accessibilityHidden(true)
        }
    }

    private func banner(_ s: Slide) -> some View {
        NavigationLink(value: s.route) {
            HStack(alignment: .center, spacing: 8) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(s.kicker.loc).font(.caption.weight(.heavy)).opacity(0.75)
                    Text(s.title.loc).font(.title2.weight(.heavy)).fixedSize(horizontal: false, vertical: true)
                    Text(s.subtitle.loc).font(.subheadline).opacity(0.85).fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 4)
                    HStack(spacing: 4) {
                        Text(s.cta.loc)
                        Image(systemName: "chevron.forward").flipsForRightToLeftLayoutDirection(true)
                    }
                    .font(.subheadline.bold())
                    .foregroundStyle(s.dark ? .white : .black)
                    .padding(.horizontal, 14).padding(.vertical, 9)
                    .background(s.dark ? .black : .white, in: .capsule)
                }
                .frame(maxWidth: s.photo ? 190 : .infinity, alignment: .leading)
                Spacer(minLength: 0)
                if !s.photo {
                    BundleImage(name: s.image).padding(12)
                        .frame(width: 124, height: 124)
                        .background(.white, in: .circle)
                        .shadow(color: .black.opacity(0.2), radius: 12, y: 6)
                }
            }
            .foregroundStyle(s.dark ? .black : .white)
            .padding(20)
            .frame(height: 220)
            .background {
                ZStack(alignment: .trailing) {
                    LinearGradient(colors: s.colors.count > 1 ? s.colors : s.colors + s.colors,
                                   startPoint: .topLeading, endPoint: .bottomTrailing)
                    if s.photo {
                        BundleImage(name: s.image, fill: true, maxPixel: 900)
                            .frame(width: 210).clipped()
                            .mask(LinearGradient(stops: [.init(color: .clear, location: 0), .init(color: .black, location: 0.35)],
                                                 startPoint: .leading, endPoint: .trailing))
                    }
                }
            }
            .overlay(alignment: .topTrailing) {
                if let brand = s.brand {
                    BrandLogo(brand: brand).frame(width: 74, height: 18)
                        .padding(.horizontal, 10).padding(.vertical, 6)
                        .background(.white, in: .capsule)
                        .padding(14)
                }
            }
            .clipShape(.rect(cornerRadius: 26))
        }
        .buttonStyle(.plain)
    }
}

// MARK: Categories

private struct CategoryRail: View {
    @Environment(Store.self) private var store
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: "Categories")
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(alignment: .top, spacing: 14) {
                    ForEach(Catalog.categories) { c in
                        NavigationLink(value: Route.catalog(Filter(category: c.id), c.name)) {
                            VStack(spacing: 8) {
                                BundleImage(name: c.image).padding(12)
                                    .frame(width: 76, height: 76)
                                    .background(.white, in: .circle)
                                    .overlay(Circle().stroke(.black.opacity(0.06)))
                                Text(c.name.loc).font(.caption.weight(.semibold))
                                    .multilineTextAlignment(.center).lineLimit(2).frame(width: 84)
                            }
                        }
                        .buttonStyle(.plain)
                    }
                }
                .scrollTargetLayout()
            }
            .scrollTargetBehavior(.viewAligned)
            .scrollClipDisabled()
        }
    }
}

// MARK: Deals

private struct Deals: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var phase
    private let deals = [2, 5, 6, 24, 16, 28].compactMap(Catalog.product)
    @State private var current: Int?
    @State private var touching = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 8) {
                        Circle().fill(.green).frame(width: 8, height: 8)
                            .phaseAnimator([1.0, 0.3]) { $0.opacity($1) } animation: { _ in .easeInOut(duration: 0.9) }
                        Text("Fresh deals. Every day.").font(.title3.bold())
                    }
                    HStack(spacing: 4) {
                        Text("Ends in")
                        Countdown().fontWeight(.bold).foregroundStyle(Color.deal)
                    }
                    .font(.subheadline).foregroundStyle(.secondary)
                }
                Spacer()
                NavigationLink(value: Route.catalog(Filter(sale: true), "Hot deals")) {
                    Text("See all").font(.subheadline.weight(.semibold))
                }
            }
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(deals) { p in
                        NavigationLink(value: Route.product(p.id)) {
                            HStack(spacing: 12) {
                                ProductPhoto(name: p.image, radius: 16, padding: 8).frame(width: 76)
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(p.name).font(.subheadline.weight(.semibold)).lineLimit(2)
                                    Text(money(p.price)).font(.subheadline.bold()).foregroundStyle(Color.brand).monospacedDigit()
                                    DiscountBadge(value: p.discount)
                                }
                                Spacer(minLength: 0)
                            }
                            .padding(10)
                            .frame(width: 270)
                            .background(Color(uiColor: .secondarySystemGroupedBackground), in: .rect(cornerRadius: 22))
                        }
                        .buttonStyle(.plain)
                        .id(p.id)
                    }
                }
                .scrollTargetLayout()
            }
            .scrollTargetBehavior(.viewAligned)
            .scrollPosition(id: $current)
            .scrollClipDisabled()
            .onScrollPhaseChange { _, new in touching = new != .idle }
            .task(id: touching) {
                // Auto-rotate like the web carousel; stops while touched, in background, or with Reduce Motion.
                while !Task.isCancelled && !touching && !reduceMotion {
                    try? await Task.sleep(for: .seconds(3.5))
                    guard !Task.isCancelled, !touching, phase == .active else { continue }
                    let i = deals.firstIndex { $0.id == current } ?? 0
                    withAnimation(.smooth(duration: 0.6)) { current = deals[(i + 1) % deals.count].id }
                }
            }
        }
    }
}

// MARK: Picks

private struct Picks: View {
    @Environment(Store.self) private var store
    @State private var tab = "For you"
    private let tabs = ["For you": "", "Home upgrades": "appliances", "Tech favorites": "tvs", "Kitchen heroes": "kitchen"]
    private let order = ["For you", "Home upgrades", "Tech favorites", "Kitchen heroes"]

    var list: [Product] {
        let category = tabs[tab] ?? ""
        return category.isEmpty ? Array(Catalog.products.prefix(6))
            : Array(Catalog.products.filter { $0.category == category }.prefix(6))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            SectionHeader(title: "Today’s best finds", subtitle: "Handpicked for everyday life.",
                          route: .catalog(Filter(), "Explore the store"))
            ScrollView(.horizontal, showsIndicators: false) {
                GlassEffectContainer(spacing: 8) {
                    HStack(spacing: 8) {
                        ForEach(order, id: \.self) { name in
                            Chip(label: name, selected: tab == name) { withAnimation(.snappy) { tab = name } }
                        }
                    }
                }
            }
            .scrollClipDisabled()
            ProductGrid(products: list)
                .id(tab)
                .transition(.opacity)
        }
    }
}

// MARK: Setups

private struct Setups: View {
    @Environment(Store.self) private var store

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: "Shop the setup", subtitle: "Complete looks, one tap away.")
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(Catalog.setups) { setup in
                        SetupCard(setup: setup).containerRelativeFrame(.horizontal) { w, _ in w - 40 }
                    }
                }
                .scrollTargetLayout()
            }
            .scrollTargetBehavior(.viewAligned)
            .scrollClipDisabled()
        }
    }
}

private struct SetupCard: View {
    @Environment(Store.self) private var store
    let setup: Setup
    @State private var added = 0

    var body: some View {
        let items = setup.products.compactMap(Catalog.product)
        let total = items.reduce(0) { $0 + $1.price }
        let was = items.reduce(0) { $0 + $1.oldPrice }
        VStack(alignment: .leading, spacing: 12) {
            Text(setup.name.loc).font(.caption.weight(.heavy)).opacity(0.6)
            Text(setup.title.loc).font(.title2.weight(.heavy)).fixedSize(horizontal: false, vertical: true)
            Text(setup.blurb.loc).font(.subheadline).opacity(0.75)
            HStack(spacing: -14) {
                ForEach(items) { p in
                    NavigationLink(value: Route.product(p.id)) {
                        BundleImage(name: p.image).padding(10).frame(width: 82, height: 82)
                            .background(.white, in: .circle)
                            .shadow(color: .black.opacity(0.12), radius: 8, y: 4)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.vertical, 6)
            HStack(alignment: .bottom) {
                VStack(alignment: .leading, spacing: 0) {
                    Text(money(total)).font(.headline.bold()).monospacedDigit()
                    Text("Save \(money(was - total))").font(.caption.bold()).foregroundStyle(Color.deal)
                }
                Spacer()
                Button {
                    store.addSetup(setup.products)
                    added += 1
                } label: {
                    Label("Add the set", systemImage: "bag.badge.plus").fontWeight(.bold).lineLimit(1).fixedSize()
                }
                .buttonStyle(.glassProminent)
                .tint(.brand)
                .sensoryFeedback(.success, trigger: added)
            }
        }
        .foregroundStyle(.black)
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            LinearGradient(colors: [setup.color, setup.color.opacity(0.6)], startPoint: .topLeading, endPoint: .bottomTrailing),
            in: .rect(cornerRadius: 28)
        )
    }
}

// MARK: Brands, benefits, recent

private struct BrandRail: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: "Our brands", route: .brands)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(Catalog.brands, id: \.self) { b in
                        NavigationLink(value: Route.catalog(Filter(brands: [b]), b)) {
                            BrandLogo(brand: b).padding(14)
                                .frame(width: 84, height: 84)
                                .background(.white, in: .rect(cornerRadius: 22))
                                .overlay(RoundedRectangle(cornerRadius: 22).stroke(.black.opacity(0.06)))
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(b)
                    }
                }
            }
            .scrollClipDisabled()
        }
    }
}

private struct Benefits: View {
    private let items = [
        ("shippingbox.fill", "Free delivery", "On orders over 100,000 IQD"),
        ("arrow.uturn.backward.circle.fill", "7-day returns", "Unused, in original box"),
        ("creditcard.fill", "Pay your way", "FIB, Qi, ZainCash, cash"),
        ("checkmark.shield.fill", "1-year warranty", "On every product"),
    ]
    var body: some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
            ForEach(items, id: \.1) { icon, title, text in
                VStack(alignment: .leading, spacing: 6) {
                    Image(systemName: icon).font(.title2).foregroundStyle(Color.brand)
                    Text(title.loc).font(.subheadline.bold())
                    Text(text.loc).font(.caption).foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, minHeight: 96, alignment: .topLeading)
                .padding(14)
                .background(Color(uiColor: .secondarySystemGroupedBackground), in: .rect(cornerRadius: 20))
            }
        }
    }
}

struct RecentlyViewed: View {
    @Environment(Store.self) private var store
    var title = "Recently viewed"
    var body: some View {
        if !store.viewed.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text(title.loc).font(.title3.bold())
                    Spacer()
                    Button("Clear") { withAnimation { store.viewed = [] } }.font(.subheadline.weight(.semibold))
                }
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 12) {
                        ForEach(store.viewed.compactMap(Catalog.product)) { p in
                            NavigationLink(value: Route.product(p.id)) {
                                VStack(alignment: .leading, spacing: 4) {
                                    ProductPhoto(name: p.image, radius: 18, padding: 10).frame(width: 120)
                                    Text(p.name).font(.caption.weight(.semibold)).lineLimit(2, reservesSpace: true)
                                    Text(money(p.price)).font(.caption.bold()).foregroundStyle(Color.brand)
                                }
                                .frame(width: 120)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .scrollClipDisabled()
            }
        }
    }
}

// MARK: Product finder

private struct ProductFinder: View {
    @State private var category = "all"
    @State private var budget = 2_500_000
    private let budgets = [(50_000, "Under 50,000 IQD"), (250_000, "Under 250,000 IQD"),
                           (750_000, "Under 750,000 IQD"), (2_500_000, "Any budget")]

    var body: some View {
        let filter = Filter(category: category, maxPrice: budget, inStock: true)
        let matches = Shop.filter(filter)
        VStack(alignment: .leading, spacing: 14) {
            Label("Find your pick", systemImage: "slider.horizontal.3").font(.title3.bold())
            HStack(spacing: 10) {
                picker("Looking for", selection: $category,
                       options: [("all", "Everything")] + Catalog.categories.map { ($0.id, $0.name) })
                picker("Budget", selection: $budget, options: budgets)
            }
            HStack(spacing: -10) {
                ForEach(matches.prefix(4)) { p in
                    ProductPhoto(name: p.image, radius: 20, padding: 5, maxPixel: 120)
                        .frame(width: 40, height: 40).clipShape(.circle)
                        .overlay(Circle().stroke(Color(uiColor: .secondarySystemGroupedBackground), lineWidth: 2))
                }
                Text("\(matches.count) matches")
                    .font(.subheadline.weight(.semibold)).monospacedDigit()
                    .contentTransition(.numericText())
                    .padding(.leading, matches.isEmpty ? 0 : 20)
                Spacer()
                NavigationLink(value: Route.catalog(filter, "Your picks")) {
                    Label("Show", systemImage: "chevron.forward").labelStyle(.titleAndIcon)
                }
                .buttonStyle(.glassProminent).tint(.brand)
                .disabled(matches.isEmpty)
            }
            .animation(.snappy, value: matches)
        }
        .padding(18)
        .background(Color(uiColor: .secondarySystemGroupedBackground), in: .rect(cornerRadius: 28))
    }

    private func picker<V: Hashable>(_ title: String, selection: Binding<V>, options: [(V, String)]) -> some View {
        Menu {
            Picker(title.loc, selection: selection) {
                ForEach(options, id: \.0) { Text($0.1.loc).tag($0.0) }
            }
        } label: {
            VStack(alignment: .leading, spacing: 2) {
                Text(title.loc).font(.caption).foregroundStyle(.secondary)
                HStack(spacing: 4) {
                    Text((options.first { $0.0 == selection.wrappedValue }?.1 ?? "").loc)
                        .font(.subheadline.bold()).lineLimit(1)
                    Image(systemName: "chevron.up.chevron.down").font(.caption2)
                }
                .foregroundStyle(.primary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 14).padding(.vertical, 10)
            .glassEffect(.regular.interactive(), in: .rect(cornerRadius: 16))
        }
    }
}

// MARK: Search pill

/// Search front and center, like the big store apps: one tap opens the search tab with the keyboard up.
private struct SearchPill: View {
    @Environment(Store.self) private var store
    var body: some View {
        Button {
            store.tab = .search
            store.focusSearch = true
        } label: {
            HStack(spacing: 10) {
                Image(systemName: "magnifyingglass").fontWeight(.semibold)
                Text("What are you looking for?").lineLimit(1)
                Spacer(minLength: 0)
            }
            .font(.body)
            .foregroundStyle(.secondary)
            .padding(.horizontal, 18)
            .frame(minHeight: 52)
            .contentShape(.capsule)
        }
        .buttonStyle(.plain)
        .glassEffect(.regular.interactive(), in: .capsule)
        .padding(.top, -10)
        .accessibilityLabel("Search Botan Mall")
    }
}
