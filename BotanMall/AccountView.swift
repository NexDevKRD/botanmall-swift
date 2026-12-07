import SwiftUI

struct AccountView: View {
    @Environment(Store.self) private var store
    @AppStorage("botan-name") private var name = ""
    @State private var reference = ""
    @State private var confirmReset = false

    var body: some View {
        @Bindable var store = store
        List {
            Section {
                HStack(spacing: 14) {
                    Text(String(name.trimmingCharacters(in: .whitespaces).first ?? "B").uppercased())
                        .font(.title.bold()).foregroundStyle(.white)
                        .frame(width: 64, height: 64)
                        .background(LinearGradient(colors: [.brand, .brandDeep], startPoint: .topLeading, endPoint: .bottomTrailing),
                                    in: .circle)
                    VStack(alignment: .leading, spacing: 4) {
                        TextField("Your name", text: $name).font(.title3.bold())
                        CityMenu().font(.caption).foregroundStyle(.secondary)
                    }
                }
                .padding(.vertical, 6)
                HStack(spacing: 10) {
                    stat("\(store.orders.count)", "Orders", .orders)
                    stat("\(store.wishlist.count)", "Saved", .wishlist)
                    Button { store.tab = .cart } label: { statLabel("\(store.cartCount)", "In bag") }
                        .buttonStyle(.plain)
                }
                .listRowInsets(EdgeInsets(top: 8, leading: 12, bottom: 12, trailing: 12))
            }

            Section("Shopping") {
                NavigationLink(value: Route.orders) { Label("Your orders", systemImage: "shippingbox") }
                NavigationLink(value: Route.wishlist) {
                    LabeledContent { Text("\(store.wishlist.count)") } label: { Label("Wishlist", systemImage: "heart") }
                }
                Button { store.showCompare = true } label: {
                    LabeledContent { Text("\(store.compare.count)/3") } label: {
                        Label("Compare", systemImage: "square.split.2x1")
                    }
                }
                .foregroundStyle(.primary)
            }

            Section {
                HStack {
                    TextField("Order reference, e.g. BM-…", text: $reference)
                        .textInputAutocapitalization(.characters).autocorrectionDisabled()
                        .onSubmit(track)
                    Button("Track", action: track).buttonStyle(.glass).disabled(reference.isEmpty)
                }
            } header: { Text("Track order") }

            Section("Preferences") {
                Picker(selection: $store.language) {
                    ForEach(Language.allCases) { Text($0.label).tag($0) }
                } label: { Label("Language", systemImage: "globe") }
                Picker(selection: $store.city) {
                    ForEach(Catalog.cities, id: \.self) { Text($0.loc).tag($0) }
                } label: { Label("Delivery city", systemImage: "location") }
                Picker(selection: $store.appearance) {
                    ForEach(Appearance.allCases) { Label($0.name.loc, systemImage: $0.symbol).tag($0) }
                } label: { Label("Appearance", systemImage: store.appearance.symbol) }
            }

            Section {
                NavigationLink(value: Route.installments) { Label("Installment calculator", systemImage: "creditcard") }
                NavigationLink(value: Route.brands) { Label("All brands", systemImage: "tag") }
            }

            Section("Help & support") {
                ForEach(InfoPage.allCases) { page in
                    NavigationLink(value: Route.info(page)) { Label(page.name.loc, systemImage: page.symbol) }
                }
            }

            Section("We accept") { PaymentStrip().listRowInsets(EdgeInsets(top: 10, leading: 16, bottom: 10, trailing: 16)) }

            Section {
                Button("Reset demo data", role: .destructive) { confirmReset = true }
            } footer: {
                Text("Botan Mall preview · sample products, prices and stock. Everything stays on this device.")
            }
        }
        .navigationTitle("Account")
        .confirmationDialog("Clear bag, favorites, compare and demo orders?", isPresented: $confirmReset, titleVisibility: .visible) {
            Button("Reset everything", role: .destructive) { store.resetDemo() }
        }
    }

    private func track() {
        let ref = reference.trimmingCharacters(in: .whitespaces)
        guard !ref.isEmpty else { return }
        store.paths[.account, default: []].append(.order(ref))
    }

    private func stat(_ value: String, _ label: String, _ route: Route) -> some View {
        NavigationLink(value: route) { statLabel(value, label) }.buttonStyle(.plain)
    }

    private func statLabel(_ value: String, _ label: String) -> some View {
        VStack(spacing: 2) {
            Text(value).font(.title3.bold()).monospacedDigit().contentTransition(.numericText())
            Text(label.loc).font(.caption).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, minHeight: 58)
        .glassEffect(.regular.interactive(), in: .rect(cornerRadius: 18))
    }
}
