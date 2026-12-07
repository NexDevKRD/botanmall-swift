import SwiftUI

struct ProductView: View {
    @Environment(Store.self) private var store
    let id: Int
    @State private var qty = 1
    @State private var months = 6
    @State private var added = 0
    @State private var zoom = false

    var body: some View {
        if let p = Catalog.product(id) {
            content(p)
        } else {
            ContentUnavailableView("Product not found", systemImage: "shippingbox")
        }
    }

    private func content(_ p: Product) -> some View {
        let related = Catalog.products.filter { $0.category == p.category && $0.id != p.id }
        return ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                ProductPhoto(name: p.image, radius: 32, padding: 28, maxPixel: 1080)
                    .scaleEffect(zoom ? 1.04 : 1)
                    .overlay(alignment: .topLeading) {
                        HStack(spacing: 6) {
                            DiscountBadge(value: p.discount)
                            Text(p.tag.loc).font(.caption.bold()).foregroundStyle(.black)
                                .padding(.horizontal, 8).padding(.vertical, 4)
                                .background(Color.sun, in: .capsule)
                        }
                        .padding(16)
                    }
                    .onTapGesture { withAnimation(.spring(duration: 0.35, bounce: 0.4)) { zoom.toggle() } }

                VStack(alignment: .leading, spacing: 8) {
                    Text(p.brand.uppercased()).font(.caption.weight(.heavy)).foregroundStyle(Color.brand)
                    Text(p.name).font(.title2.weight(.heavy))
                    Rating(product: p)
                    HStack(alignment: .bottom) {
                        Price(product: p, large: true)
                        Spacer()
                        Text("Save \(money(p.oldPrice - p.price))")
                            .font(.caption.bold()).foregroundStyle(Color.deal)
                            .padding(.horizontal, 10).padding(.vertical, 6)
                            .background(Color.deal.opacity(0.1), in: .capsule)
                    }
                    .padding(.top, 4)
                    stock(p)
                }

                card {
                    VStack(alignment: .leading, spacing: 12) {
                        Label("Pay over time", systemImage: "calendar").font(.headline)
                        Picker("Months", selection: $months) {
                            ForEach([3, 6, 12], id: \.self) { Text("\($0) months").tag($0) }
                        }
                        .pickerStyle(.segmented)
                        HStack(alignment: .firstTextBaseline) {
                            Text(money(Int((Double(p.price) / Double(months)).rounded(.up))))
                                .font(.title3.bold()).monospacedDigit()
                                .contentTransition(.numericText())
                            Text("/ month").foregroundStyle(.secondary)
                        }
                        .animation(.snappy, value: months)
                        Text("Sample 0% plan for this preview. Real terms depend on the provider.")
                            .font(.caption).foregroundStyle(.secondary)
                    }
                }

                card {
                    VStack(alignment: .leading, spacing: 14) {
                        perk("shippingbox.fill", p.price >= Shop.freeDeliveryAt ? "Free delivery to \(store.tr(store.city))"
                             : "Delivery \(money(Shop.deliveryFee)) · free over \(money(Shop.freeDeliveryAt))")
                        perk("storefront.fill", "Or pick it up in store, free")
                        perk("arrow.uturn.backward.circle.fill", "7-day returns on unused items")
                        perk("checkmark.shield.fill", "1-year warranty")
                    }
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text("About this product").font(.headline)
                    Text(p.description.loc).foregroundStyle(.secondary)
                }

                VStack(alignment: .leading, spacing: 0) {
                    Text("Specifications").font(.headline).padding(.bottom, 8)
                    ForEach(p.specs, id: \.key) { s in
                        HStack(alignment: .top) {
                            Text(s.key.loc).foregroundStyle(.secondary)
                            Spacer()
                            Text(s.value.loc).fontWeight(.semibold).multilineTextAlignment(.trailing)
                        }
                        .font(.subheadline)
                        .padding(.vertical, 10)
                        Divider()
                    }
                }

                VStack(alignment: .leading, spacing: 10) {
                    Text("Pay with").font(.headline)
                    PaymentStrip()
                }

                if !related.isEmpty {
                    VStack(alignment: .leading, spacing: 12) {
                        SectionHeader(title: "You might also like",
                                      route: .catalog(Filter(category: p.category), p.categoryName))
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(alignment: .top, spacing: 14) {
                                ForEach(related.prefix(8)) { ProductCard(product: $0).frame(width: 170) }
                            }
                        }
                        .scrollClipDisabled()
                    }
                }
            }
            .padding(16)
        }
        .background(Color.canvas)
        .navigationBarTitleDisplayMode(.inline)
        .toolbarVisibility(.hidden, for: .tabBar)
        .toolbar {
            ToolbarItemGroup(placement: .topBarTrailing) {
                ShareLink(item: "\(p.name) · \(money(p.price)) · Botan Mall")
                Button { store.toggleCompare(p.id) } label: {
                    Image(systemName: store.compare.contains(p.id) ? "square.split.2x1.fill" : "square.split.2x1")
                }
                .accessibilityLabel("Compare")
                Button { store.toggleWish(p.id) } label: {
                    Image(systemName: store.wishlist.contains(p.id) ? "heart.fill" : "heart")
                        .foregroundStyle(store.wishlist.contains(p.id) ? Color.deal : .primary)
                        .symbolEffect(.bounce, value: store.wishlist.contains(p.id))
                }
                .accessibilityLabel("Wishlist")
            }
        }
        .safeAreaInset(edge: .bottom) { buyBar(p) }
        .onAppear { store.viewedProduct(p.id) }
        .sensoryFeedback(.success, trigger: added)
    }

    private func buyBar(_ p: Product) -> some View {
        GlassEffectContainer(spacing: 10) {
            HStack(spacing: 10) {
                HStack(spacing: 0) {
                    Button { qty = max(1, qty - 1) } label: { Image(systemName: "minus").frame(width: 40, height: 48) }
                        .disabled(qty <= 1)
                    Text("\(qty)").font(.headline).monospacedDigit().frame(minWidth: 22)
                        .contentTransition(.numericText())
                    Button { qty = min(max(1, p.stock - store.qty(p.id)), qty + 1) } label: {
                        Image(systemName: "plus").frame(width: 40, height: 48)
                    }
                    .disabled(qty >= p.stock - store.qty(p.id))
                }
                .buttonStyle(.plain)
                .fontWeight(.bold)
                .glassEffect(.regular.interactive(), in: .capsule)
                .animation(.snappy, value: qty)

                Button {
                    if store.add(p.id, qty: qty) { added += 1; qty = 1 }
                } label: {
                    Label(p.stock == 0 ? "Sold out" : "Add to cart" as LocalizedStringKey, systemImage: "bag.badge.plus")
                        .font(.headline)
                        .frame(maxWidth: .infinity, minHeight: 36)
                }
                .buttonStyle(.glassProminent)
                .controlSize(.large)
                .tint(.brand)
                .disabled(p.stock == 0)
            }
        }
        .padding(.horizontal, 16)
        .padding(.bottom, 4)
    }

    private func stock(_ p: Product) -> some View {
        let left = p.stock
        return Label(left == 0 ? "Sold out for now" : left <= 5 ? "Only \(left) left — order soon" : "In stock, ready to ship" as LocalizedStringKey,
                     systemImage: left == 0 ? "xmark.circle.fill" : "checkmark.circle.fill")
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(left == 0 ? .red : left <= 5 ? .orange : .green)
    }

    private func perk(_ icon: String, _ text: LocalizedStringKey) -> some View {
        Label { Text(text).font(.subheadline) } icon: { Image(systemName: icon).foregroundStyle(Color.brand) }
    }

    private func card<C: View>(@ViewBuilder _ content: () -> C) -> some View {
        content()
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(16)
            .background(Color(uiColor: .secondarySystemGroupedBackground), in: .rect(cornerRadius: 22))
    }
}

struct CompareView: View {
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let items = store.compare.compactMap(Catalog.product)
        let keys = items.flatMap { $0.specs.map(\.key) }.reduce(into: [String]()) { if !$0.contains($1) { $0.append($1) } }
        NavigationStack {
            Group {
                if items.isEmpty {
                    ContentUnavailableView("Nothing to compare", systemImage: "square.split.2x1",
                                           description: Text("Add up to 3 products from their page."))
                } else {
                    ScrollView([.horizontal, .vertical]) {
                        Grid(alignment: .leading, horizontalSpacing: 14, verticalSpacing: 12) {
                            GridRow {
                                Color.clear.frame(width: 90, height: 1)
                                ForEach(items) { p in
                                    VStack(alignment: .leading, spacing: 6) {
                                        ProductPhoto(name: p.image, radius: 18, padding: 10)
                                            .overlay(alignment: .topTrailing) {
                                                Button { withAnimation { store.toggleCompare(p.id) } } label: {
                                                    Image(systemName: "xmark").font(.caption.bold()).frame(width: 28, height: 28)
                                                }
                                                .buttonStyle(.plain)
                                                .glassEffect(.regular.interactive(), in: .circle)
                                                .padding(6)
                                            }
                                        Text(p.name).font(.subheadline.bold()).lineLimit(3, reservesSpace: true)
                                    }
                                    .frame(width: 150)
                                }
                            }
                            row("Price", items) { Text(money($0.price)).bold().foregroundStyle(Color.brand) }
                            row("Rating", items) { Rating(product: $0) }
                            row("Brand", items) { Text($0.brand) }
                            row("Stock", items) { Text($0.stock == 0 ? "Sold out" : "\($0.stock) left" as LocalizedStringKey) }
                            ForEach(keys, id: \.self) { key in
                                row(key, items) { p in Text((p.specs.first { $0.key == key }?.value ?? "—").loc) }
                            }
                            GridRow {
                                Color.clear.frame(width: 1, height: 1)
                                ForEach(items) { p in
                                    Button("Add to cart") { store.add(p.id) }
                                        .buttonStyle(.glassProminent).tint(.brand).disabled(p.stock == 0)
                                }
                            }
                        }
                        .padding(16)
                    }
                }
            }
            .navigationTitle("Compare")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Clear") { store.compare = [] }.disabled(items.isEmpty)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done", systemImage: "checkmark") { dismiss() }
                }
            }
        }
    }

    private func row<C: View>(_ label: String, _ items: [Product], @ViewBuilder _ cell: @escaping (Product) -> C) -> some View {
        GridRow(alignment: .top) {
            Text(label.loc).font(.caption.weight(.semibold)).foregroundStyle(.secondary).frame(width: 90, alignment: .leading)
            ForEach(items) { cell($0).font(.subheadline).frame(width: 150, alignment: .leading) }
        }
    }
}
