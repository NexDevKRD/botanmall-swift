import SwiftUI

/// Search tab, built like the big store apps: recent and trending searches before you type,
/// instant results with sort, quick filters, grid or list, and "did you mean" while you type.
struct SearchView: View {
    @Environment(Store.self) private var store
    @FocusState private var focused: Bool
    /// The query results are computed from, updated a beat after typing stops.
    @State private var query = ""
    @State private var options = Filter()
    @AppStorage("botan-search-grid") private var grid = true

    private let trending = ["iPhone", "air fryer", "PlayStation", "television", "coffee", "Dyson", "laptop", "موبايل", "قاوە"]

    var body: some View {
        @Bindable var store = store
        let q = query.trimmingCharacters(in: .whitespaces)
        ScrollView {
            if q.isEmpty { idle } else { results(q) }
        }
        .scrollDismissesKeyboard(.immediately)
        .background(Color.canvas)
        .navigationTitle("Search")
        .navigationBarTitleDisplayMode(.inline)
        .searchable(text: $store.searchQuery, prompt: "What are you looking for?")
        .searchFocused($focused)
        .task(id: store.focusSearch) {
            guard store.focusSearch else { return }
            focused = true
            store.focusSearch = false
        }
        .task(id: store.searchQuery) {
            let typed = store.searchQuery
            if !typed.trimmingCharacters(in: .whitespaces).isEmpty {
                try? await Task.sleep(for: .milliseconds(160))
                guard !Task.isCancelled else { return }
            }
            withAnimation(.snappy) { query = typed }
        }
        .onSubmit(of: .search) { store.rememberSearch(store.searchQuery) }
        .onChange(of: store.paths[.search, default: []].count) { old, new in
            if new > old { store.rememberSearch(store.searchQuery) }
        }
    }

    private func run(_ text: String) {
        store.searchQuery = text
        store.rememberSearch(text)
        focused = false
    }

    // MARK: Before typing

    private var idle: some View {
        VStack(alignment: .leading, spacing: 28) {
            if !store.recentSearches.isEmpty {
                VStack(alignment: .leading, spacing: 4) {
                    header("Recent searches") {
                        Button("Clear") { withAnimation { store.recentSearches = [] } }.font(.subheadline.weight(.semibold))
                    }
                    ForEach(store.recentSearches, id: \.self) { term in
                        HStack(spacing: 12) {
                            Button { run(term) } label: {
                                HStack(spacing: 12) {
                                    Image(systemName: "clock.arrow.circlepath").foregroundStyle(.secondary)
                                    Text(verbatim: term).foregroundStyle(.primary)
                                    Spacer(minLength: 0)
                                }
                                .frame(minHeight: 44)
                                .contentShape(.rect)
                            }
                            .buttonStyle(.plain)
                            Button { withAnimation { store.recentSearches.removeAll { $0 == term } } } label: {
                                Image(systemName: "xmark").font(.caption.bold()).foregroundStyle(.tertiary)
                                    .frame(width: 44, height: 44)
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("Remove")
                        }
                        Divider()
                    }
                }
                .padding(.horizontal, 16)
            }

            VStack(alignment: .leading, spacing: 12) {
                header("Trending now") { EmptyView() }
                FlowLayout(spacing: 8) {
                    ForEach(Array(trending.enumerated()), id: \.offset) { i, term in
                        Button { run(term) } label: {
                            HStack(spacing: 6) {
                                Image(systemName: i < 3 ? "flame.fill" : "arrow.up.right")
                                    .foregroundStyle(i < 3 ? Color.deal : .secondary)
                                Text(verbatim: term)
                            }
                            .font(.subheadline.weight(.semibold))
                            .padding(.horizontal, 14).padding(.vertical, 9)
                        }
                        .buttonStyle(.plain)
                        .glassEffect(.regular.interactive(), in: .capsule)
                    }
                }
                Text("Typos, synonyms, Arabic and Kurdish all work.").font(.footnote).foregroundStyle(.secondary)
            }
            .padding(.horizontal, 16)

            VStack(alignment: .leading, spacing: 14) {
                header("Shop by category") { EmptyView() }
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 4), spacing: 16) {
                    ForEach(Catalog.categories) { c in
                        NavigationLink(value: Route.catalog(Filter(category: c.id), c.name)) {
                            VStack(spacing: 6) {
                                ProductPhoto(name: c.image, radius: 100, padding: 10, maxPixel: 220)
                                    .overlay(Circle().stroke(.primary.opacity(0.08)))
                                Text(c.name.loc).font(.caption.weight(.semibold)).lineLimit(2)
                                    .multilineTextAlignment(.center).foregroundStyle(.primary)
                            }
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(.horizontal, 16)

            VStack(alignment: .leading, spacing: 12) {
                header("Top deals") {
                    NavigationLink(value: Route.catalog(Filter(sale: true), "Hot deals")) {
                        Text("See all").font(.subheadline.weight(.semibold))
                    }
                }
                .padding(.horizontal, 16)
                ScrollView(.horizontal, showsIndicators: false) {
                    LazyHStack(alignment: .top, spacing: 14) {
                        ForEach(Catalog.products.sorted { $0.discount > $1.discount }.prefix(8)) {
                            ProductCard(product: $0).frame(width: 168)
                        }
                    }
                    .padding(.horizontal, 16)
                }
                .scrollClipDisabled()
            }

            RecentlyViewed().padding(.horizontal, 16)
        }
        .padding(.vertical, 12)
    }

    private func header<Trailing: View>(_ title: String, @ViewBuilder trailing: () -> Trailing) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title.loc).font(.title3.bold())
            Spacer()
            trailing().tint(.brand)
        }
    }

    // MARK: While typing

    private func results(_ q: String) -> some View {
        var filter = options
        filter.query = q
        let list = Shop.filter(filter)
        let fix = Shop.suggestion(for: q)
        let cats = Shop.matchCategories(fix ?? q)
        let brands = Shop.matchBrands(fix ?? q)

        return LazyVStack(alignment: .leading, spacing: 16, pinnedViews: [.sectionHeaders]) {
            Section {
                if let fix {
                    Button { run(fix) } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "wand.and.sparkles").foregroundStyle(Color.brand)
                            Text("Did you mean").foregroundStyle(.secondary)
                            Text(verbatim: fix).bold().foregroundStyle(Color.brand)
                        }
                        .font(.subheadline)
                    }
                    .buttonStyle(.plain)
                    .padding(.horizontal, 16)
                }

                if !cats.isEmpty || !brands.isEmpty {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(cats) { c in
                                pill(c.name.loc, c.symbol, .catalog(Filter(category: c.id), c.name))
                            }
                            ForEach(brands, id: \.self) { b in
                                pill(LocalizedStringKey(stringLiteral: b), "tag", .catalog(Filter(brands: [b]), b))
                            }
                        }
                        .padding(.horizontal, 16)
                    }
                    .scrollClipDisabled()
                }

                Text("\(list.count) results")
                    .font(.subheadline.weight(.semibold)).foregroundStyle(.secondary)
                    .contentTransition(.numericText())
                    .padding(.horizontal, 16)

                if list.isEmpty {
                    empty(q)
                } else if grid {
                    ProductGrid(products: list).padding(.horizontal, 16)
                } else {
                    LazyVStack(spacing: 10) {
                        ForEach(list) { ProductRow(product: $0, highlight: q) }
                    }
                    .padding(.horizontal, 16)
                }
            } header: {
                controls
            }
        }
        .padding(.bottom, 24)
        .animation(.snappy, value: list)
    }

    private func pill(_ title: LocalizedStringKey, _ symbol: String, _ route: Route) -> some View {
        NavigationLink(value: route) {
            Label(title, systemImage: symbol).font(.subheadline.weight(.semibold))
                .padding(.horizontal, 14).padding(.vertical, 9)
        }
        .buttonStyle(.plain)
        .glassEffect(.regular.interactive(), in: .capsule)
    }

    /// Sticky bar: sort, quick filters, brand, grid or list.
    private var controls: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            GlassEffectContainer(spacing: 8) {
                HStack(spacing: 8) {
                    Menu {
                        Picker("Sort", selection: $options.sort.animation()) {
                            ForEach(Sort.allCases) { Text($0.rawValue.loc).tag($0) }
                        }
                    } label: {
                        chipLabel(options.sort.rawValue, "arrow.up.arrow.down", options.sort != .featured)
                    }
                    Chip(label: "In stock", symbol: "checkmark.circle", selected: options.inStock) {
                        withAnimation(.snappy) { options.inStock.toggle() }
                    }
                    Chip(label: "On sale", symbol: "tag", selected: options.sale) {
                        withAnimation(.snappy) { options.sale.toggle() }
                    }
                    Chip(label: "Under 250,000 IQD", selected: options.maxPrice == 250_000) {
                        withAnimation(.snappy) { options.maxPrice = options.maxPrice == 250_000 ? 2_500_000 : 250_000 }
                    }
                    Menu {
                        ForEach(Catalog.allBrands, id: \.self) { b in
                            Toggle(b, isOn: Binding {
                                options.brands.contains(b)
                            } set: { on in
                                withAnimation(.snappy) { if on { options.brands.insert(b) } else { options.brands.remove(b) } }
                            })
                        }
                    } label: {
                        chipLabel("Brand", "line.3.horizontal.decrease",
                                  !options.brands.isEmpty)
                    }
                    Button {
                        withAnimation(.snappy) { grid.toggle() }
                    } label: {
                        Image(systemName: grid ? "list.bullet" : "square.grid.2x2")
                            .font(.subheadline.weight(.semibold))
                            .contentTransition(.symbolEffect(.replace))
                            .frame(width: 40, height: 38)
                    }
                    .buttonStyle(.plain)
                    .glassEffect(.regular.interactive(), in: .capsule)
                    .accessibilityLabel(grid ? "Show as list" : "Show as grid")
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
            }
        }
        .background(Color.canvas.opacity(0.92))
    }

    private func chipLabel(_ title: String, _ symbol: String, _ on: Bool) -> some View {
        HStack(spacing: 6) {
            Image(systemName: symbol)
            Text(title.loc)
            Image(systemName: "chevron.down").font(.caption2.bold())
        }
        .font(.subheadline.weight(.semibold))
        .foregroundStyle(on ? .white : .primary)
        .padding(.horizontal, 14).padding(.vertical, 9)
        .glassEffect(on ? .regular.tint(.brand).interactive() : .regular.interactive(), in: .capsule)
    }

    private func empty(_ q: String) -> some View {
        VStack(spacing: 20) {
            ContentUnavailableView.search(text: q)
            if options != Filter() {
                Button("Reset filters") { withAnimation { options = Filter() } }
                    .buttonStyle(.glassProminent).tint(.brand)
            }
            VStack(alignment: .leading, spacing: 12) {
                Text("Popular right now").font(.title3.bold())
                ProductGrid(products: Array(Catalog.products.prefix(4)))
            }
            .padding(.horizontal, 16)
        }
    }
}

/// List-style result row: photo, name with the searched words highlighted, rating, price, add.
struct ProductRow: View {
    let product: Product
    var highlight = ""

    var body: some View {
        NavigationLink(value: Route.product(product.id)) {
            HStack(alignment: .top, spacing: 14) {
                ProductPhoto(name: product.image, radius: 16, padding: 8, maxPixel: 260)
                    .frame(width: 96)
                    .overlay(alignment: .topLeading) {
                        if product.discount > 0 {
                            Text("−\(product.discount)%").font(.caption2.bold()).foregroundStyle(.white)
                                .padding(.horizontal, 6).padding(.vertical, 3)
                                .background(Color.deal, in: .capsule).padding(6)
                        }
                    }
                VStack(alignment: .leading, spacing: 4) {
                    Text(product.brand.uppercased()).font(.caption2.weight(.bold)).foregroundStyle(.secondary)
                    Text(marked).font(.subheadline).lineLimit(2).multilineTextAlignment(.leading)
                    Rating(product: product)
                    Price(product: product)
                    if product.stock == 0 {
                        Text("Sold out").font(.caption.bold()).foregroundStyle(.red)
                    } else if product.price >= Shop.freeDeliveryAt {
                        Label("Free delivery", systemImage: "shippingbox").font(.caption).foregroundStyle(.green)
                    }
                }
                Spacer(minLength: 40)
            }
            .padding(10)
            .background(Color(uiColor: .secondarySystemGroupedBackground), in: .rect(cornerRadius: 20))
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .overlay(alignment: .bottomTrailing) { AddButton(product: product).padding(10) }
        .contextMenu { QuickActions(product: product) } preview: { QuickView(product: product) }
    }

    private var marked: AttributedString {
        var text = AttributedString(product.name)
        text.font = .subheadline.weight(.medium)
        for word in highlight.split(separator: " ") where word.count >= 2 {
            if let range = text.range(of: String(word), options: [.caseInsensitive, .diacriticInsensitive]) {
                text[range].font = .subheadline.weight(.heavy)
                text[range].foregroundColor = .brand
            }
        }
        return text
    }
}
