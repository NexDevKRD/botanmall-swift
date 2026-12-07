import SwiftUI

struct CategoriesView: View {
    @Environment(Store.self) private var store

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                HStack(spacing: 12) {
                    shortcut("All products", "square.grid.3x3.fill", .catalog(Filter(), "Explore the store"), .brand)
                    shortcut("Hot deals", "bolt.fill", .catalog(Filter(sale: true), "Hot deals"), .deal)
                }
                shortcut("All brands", "tag.fill", .brands, .brandDeep)
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                    ForEach(Catalog.categories) { c in
                        NavigationLink(value: Route.catalog(Filter(category: c.id), c.name)) {
                            VStack(alignment: .leading, spacing: 10) {
                                ProductPhoto(name: c.image, radius: 18, padding: 16)
                                HStack {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(c.name.loc).font(.subheadline.bold()).lineLimit(1).minimumScaleFactor(0.85)
                                        Text("\(Catalog.products.count { $0.category == c.id }) products")
                                            .font(.caption).foregroundStyle(.secondary)
                                    }
                                    Spacer(minLength: 0)
                                    Image(systemName: c.symbol).foregroundStyle(Color.brand)
                                }
                            }
                            .padding(10)
                            .background(Color(uiColor: .secondarySystemGroupedBackground), in: .rect(cornerRadius: 24))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(16)
        }
        .background(Color.canvas)
        .navigationTitle("Categories")
    }

    private func shortcut(_ title: String, _ icon: String, _ route: Route, _ tint: Color) -> some View {
        NavigationLink(value: route) {
            Label(title.loc, systemImage: icon)
                .font(.headline)
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity, minHeight: 56)
                .background(tint.gradient, in: .rect(cornerRadius: 20))
        }
        .buttonStyle(.plain)
    }
}

struct CatalogView: View {
    @Environment(Store.self) private var store
    @State private var filter: Filter
    @State private var showFilters = false
    let title: String

    init(filter: Filter, title: String) {
        _filter = State(initialValue: filter)
        self.title = title
    }

    private var activeFilters: Int {
        filter.brands.count + (filter.inStock ? 1 : 0) + (filter.sale ? 1 : 0) + (filter.maxPrice < 2_500_000 ? 1 : 0)
    }

    var body: some View {
        let list = Shop.filter(filter)
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                ScrollView(.horizontal, showsIndicators: false) {
                    GlassEffectContainer(spacing: 8) {
                        HStack(spacing: 8) {
                            Chip(label: "All", selected: filter.category == "all") { filter.category = "all" }
                            ForEach(Catalog.categories) { c in
                                Chip(label: c.name, symbol: c.symbol, selected: filter.category == c.id) {
                                    withAnimation(.snappy) { filter.category = c.id }
                                }
                            }
                        }
                        .padding(.horizontal, 16)
                    }
                }
                .scrollClipDisabled()

                Text("\(list.count) results")
                    .font(.subheadline.weight(.semibold)).foregroundStyle(.secondary)
                    .padding(.horizontal, 16)
                    .contentTransition(.numericText())

                if list.isEmpty {
                    ContentUnavailableView {
                        Label("Nothing here yet", systemImage: "magnifyingglass")
                    } description: {
                        Text("Try another word, or loosen your filters.")
                    } actions: {
                        Button("Reset filters") { withAnimation { filter = Filter(category: filter.category) } }
                            .buttonStyle(.glassProminent).tint(.brand)
                    }
                    .padding(.top, 40)
                } else {
                    ProductGrid(products: list).padding(.horizontal, 16)
                        .animation(.snappy, value: list)
                }
            }
            .padding(.vertical, 12)
        }
        .background(Color.canvas)
        .navigationTitle(title.loc)
        .navigationBarTitleDisplayMode(.inline)
        .searchable(text: $filter.query, prompt: "What are you looking for?")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Picker("Sort", selection: $filter.sort) {
                        ForEach(Sort.allCases) { Text($0.rawValue.loc).tag($0) }
                    }
                } label: { Image(systemName: "arrow.up.arrow.down") }
                .accessibilityLabel("Sort")
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button { showFilters = true } label: {
                    Image(systemName: "line.3.horizontal.decrease")
                }
                .badge(activeFilters)
                .accessibilityLabel("Filters")
            }
        }
        .sheet(isPresented: $showFilters) {
            FiltersSheet(filter: $filter).presentationDetents([.medium, .large])
        }
    }
}

struct FiltersSheet: View {
    @Binding var filter: Filter
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section("Price") {
                    VStack(alignment: .leading) {
                        Text("Up to \(money(filter.maxPrice))").font(.subheadline.bold()).monospacedDigit()
                        Slider(value: Binding(get: { Double(filter.maxPrice) }, set: { filter.maxPrice = Int($0) }),
                               in: 25_000...2_500_000, step: 25_000)
                    }
                }
                Section {
                    Toggle("In stock only", isOn: $filter.inStock)
                    Toggle("On sale (20% off or more)", isOn: $filter.sale)
                }
                Section("Brands") {
                    ForEach(Catalog.allBrands, id: \.self) { b in
                        Button {
                            if filter.brands.contains(b) { filter.brands.remove(b) } else { filter.brands.insert(b) }
                        } label: {
                            HStack {
                                Text(b).foregroundStyle(.primary)
                                Spacer()
                                if filter.brands.contains(b) { Image(systemName: "checkmark").foregroundStyle(Color.brand) }
                            }
                        }
                    }
                }
            }
            .navigationTitle("Filters")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Reset") { filter = Filter(category: filter.category, query: filter.query, sort: filter.sort) }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done", systemImage: "checkmark") { dismiss() }
                }
            }
        }
    }
}

/// Wrapping row of tappable chips.
struct FlowChips: View {
    let items: [String]
    let action: (String) -> Void
    var body: some View {
        FlowLayout(spacing: 8) {
            ForEach(items, id: \.self) { item in
                Button { action(item) } label: {
                    Text(item.loc).font(.subheadline.weight(.semibold)).padding(.horizontal, 14).padding(.vertical, 8)
                }
                .buttonStyle(.plain)
                .glassEffect(.regular.interactive(), in: .capsule)
            }
        }
    }
}

struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let rows = arrange(proposal.width ?? .infinity, subviews)
        return CGSize(width: proposal.width ?? rows.width, height: rows.height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        for (i, p) in arrange(bounds.width, subviews).points.enumerated() {
            subviews[i].place(at: CGPoint(x: bounds.minX + p.x, y: bounds.minY + p.y), proposal: .unspecified)
        }
    }

    private func arrange(_ width: CGFloat, _ subviews: Subviews) -> (points: [CGPoint], width: CGFloat, height: CGFloat) {
        var points: [CGPoint] = [], x: CGFloat = 0, y: CGFloat = 0, rowH: CGFloat = 0, maxX: CGFloat = 0
        for s in subviews {
            let size = s.sizeThatFits(.unspecified)
            if x > 0 && x + size.width > width { x = 0; y += rowH + spacing; rowH = 0 }
            points.append(CGPoint(x: x, y: y))
            x += size.width + spacing
            rowH = max(rowH, size.height)
            maxX = max(maxX, x - spacing)
        }
        return (points, maxX, y + rowH)
    }
}

struct WishlistView: View {
    @Environment(Store.self) private var store
    var body: some View {
        let list = store.wishlist.compactMap(Catalog.product)
        ScrollView {
            if list.isEmpty {
                ContentUnavailableView("Nothing saved yet", systemImage: "heart",
                                       description: Text("Tap the heart on anything you love to keep it here."))
                    .padding(.top, 80)
            } else {
                ProductGrid(products: list).padding(16)
            }
        }
        .background(Color.canvas)
        .navigationTitle("Your favorites")
        .animation(.snappy, value: list)
    }
}
