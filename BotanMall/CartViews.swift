import SwiftUI

struct CartView: View {
    @Environment(Store.self) private var store
    @State private var code = ""

    var body: some View {
        @Bindable var store = store
        let totals = store.totals
        Group {
            if store.cart.isEmpty {
                ContentUnavailableView {
                    Label("Your bag is empty", systemImage: "bag")
                } description: {
                    Text("Find something you love and it will wait for you here.")
                } actions: {
                    Button("Start exploring") { store.tab = .home }
                        .buttonStyle(.glassProminent).tint(.brand).controlSize(.large)
                }
            } else {
                List {
                    Section { deliveryProgress(totals.subtotal) }
                    Section {
                        ForEach(store.cart, id: \.id) { line in
                            if let p = Catalog.product(line.id) {
                                CartRow(product: p, qty: line.qty)
                                    .swipeActions {
                                        Button("Remove", systemImage: "trash", role: .destructive) {
                                            withAnimation { store.remove(p.id) }
                                        }
                                        Button("Save", systemImage: "heart") {
                                            if !store.wishlist.contains(p.id) { store.toggleWish(p.id) }
                                            withAnimation { store.remove(p.id) }
                                        }
                                        .tint(.pink)
                                    }
                            }
                        }
                    }
                    Section {
                        HStack {
                            Image(systemName: "tag").foregroundStyle(Color.brand)
                            TextField("Coupon code", text: $code)
                                .textInputAutocapitalization(.characters)
                                .autocorrectionDisabled()
                                .submitLabel(.done)
                                .onSubmit(apply)
                            Button(Shop.couponValid(store.coupon) ? "Remove" : "Apply" as LocalizedStringKey) {
                                if Shop.couponValid(store.coupon) { store.coupon = ""; code = "" } else { apply() }
                            }
                            .buttonStyle(.glass)
                            .disabled(code.isEmpty && store.coupon.isEmpty)
                        }
                    } footer: {
                        Text("Try BOTAN10 for 10% off, up to 50,000 IQD.")
                    }
                    Section { TotalsRows(totals: totals) }
                }
                .contentMargins(.bottom, 90, for: .scrollContent)
                .safeAreaInset(edge: .bottom) {
                    NavigationLink(value: Route.checkout) {
                        HStack {
                            Text("Checkout")
                            Spacer()
                            Text(money(totals.total)).monospacedDigit()
                        }
                        .font(.headline)
                        .padding(.horizontal, 6)
                        .frame(maxWidth: .infinity, minHeight: 36)
                    }
                    .buttonStyle(.glassProminent)
                    .controlSize(.large)
                    .tint(.brand)
                    .padding(.horizontal, 16)
                    .padding(.bottom, 8)
                }
            }
        }
        .navigationTitle("My cart")
        .toolbar {
            if !store.wishlist.isEmpty {
                NavigationLink(value: Route.wishlist) { Image(systemName: "heart") }
            }
        }
        .onAppear { code = store.coupon }
    }

    private func apply() {
        if Shop.couponValid(code) {
            store.coupon = code.uppercased()
            store.notify("BOTAN10 applied. Nice find.")
        } else {
            store.notify("That code didn’t work. Try BOTAN10.")
        }
    }

    private func deliveryProgress(_ subtotal: Int) -> some View {
        let left = Shop.freeDeliveryAt - subtotal
        return VStack(alignment: .leading, spacing: 8) {
            Label(left > 0 ? "Add \(money(left)) more for free delivery" : "You’ve unlocked free delivery" as LocalizedStringKey,
                  systemImage: left > 0 ? "shippingbox" : "checkmark.seal.fill")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(left > 0 ? Color.primary : Color.green)
            ProgressView(value: min(1, Double(subtotal) / Double(Shop.freeDeliveryAt)))
                .tint(left > 0 ? .brand : .green)
        }
        .animation(.snappy, value: subtotal)
    }
}

private struct CartRow: View {
    @Environment(Store.self) private var store
    let product: Product
    let qty: Int

    var body: some View {
        HStack(spacing: 12) {
            NavigationLink(value: Route.product(product.id)) {
                ProductPhoto(name: product.image, radius: 14, padding: 6).frame(width: 72)
            }
            .buttonStyle(.plain)
            VStack(alignment: .leading, spacing: 6) {
                Text(product.name).font(.subheadline.weight(.semibold)).lineLimit(2)
                Text(money(product.price * qty)).font(.subheadline.bold()).foregroundStyle(Color.brand).monospacedDigit()
                    .contentTransition(.numericText())
                HStack(spacing: 0) {
                    Button { withAnimation { qty == 1 ? store.remove(product.id) : store.setQty(product.id, qty - 1) } } label: {
                        Image(systemName: qty == 1 ? "trash" : "minus").frame(width: 34, height: 30)
                    }
                    Text("\(qty)").font(.subheadline.bold()).monospacedDigit().frame(minWidth: 20)
                    Button { withAnimation { store.setQty(product.id, qty + 1) } } label: {
                        Image(systemName: "plus").frame(width: 34, height: 30)
                    }
                    .disabled(qty >= product.stock)
                }
                .buttonStyle(.borderless)
                .font(.footnote.bold())
                .glassEffect(.regular.interactive(), in: .capsule)
                .sensoryFeedback(.selection, trigger: qty)
            }
        }
        .padding(.vertical, 4)
    }
}

struct TotalsRows: View {
    let totals: Totals
    var body: some View {
        Group {
            LabeledContent("Subtotal", value: money(totals.subtotal))
            if totals.savings > 0 {
                LabeledContent("Coupon BOTAN10") { Text("−" + money(totals.savings)).foregroundStyle(.green) }
            }
            LabeledContent("Delivery", value: totals.delivery == 0 ? "Free" : money(totals.delivery))
            LabeledContent { Text(money(totals.total)).bold() } label: { Text("Total").bold() }
        }
        .monospacedDigit()
    }
}

// MARK: Checkout

struct CheckoutView: View {
    @Environment(Store.self) private var store
    @AppStorage("botan-name") private var savedName = ""
    @State private var name = ""
    @State private var phone = ""
    @State private var email = ""
    @State private var city = ""
    @State private var pickup = false
    @State private var address = ""
    @State private var payment = "Cash"
    @State private var error = ""
    @State private var shake = 0
    @State private var placed: Order?

    var body: some View {
        if let placed {
            OrderSuccess(order: placed)
        } else if store.cart.isEmpty {
            ContentUnavailableView("A little empty at checkout.", systemImage: "bag",
                                   description: Text("Add something to your bag first."))
        } else {
            form
        }
    }

    private var form: some View {
        let totals = Shop.totals(store.cart, coupon: store.coupon, pickup: pickup)
        return Form {
            Section {
                Label("Demo checkout. Use sample details: no real order, payment or delivery is created.",
                      systemImage: "info.circle")
                    .font(.footnote).foregroundStyle(.secondary)
            }
            Section("A little about you") {
                TextField("Full name", text: $name).textContentType(.name)
                TextField("Phone number (0750 000 0000)", text: $phone).keyboardType(.phonePad).textContentType(.telephoneNumber)
                TextField("Email (optional)", text: $email).keyboardType(.emailAddress)
                    .textContentType(.emailAddress).textInputAutocapitalization(.never)
            }
            Section("Getting it to you") {
                Picker("Method", selection: $pickup.animation()) {
                    Text("Delivery").tag(false)
                    Text("Store pickup").tag(true)
                }
                .pickerStyle(.segmented)
                Picker("City", selection: $city) {
                    ForEach(Catalog.cities, id: \.self) { Text($0.loc) }
                }
                if !pickup {
                    TextField("Street, building, nearest landmark", text: $address, axis: .vertical)
                        .lineLimit(2...4)
                        .textContentType(.fullStreetAddress)
                }
            }
            Section("How you’d like to pay") {
                ForEach(Catalog.payments) { p in
                    Button { payment = p.name } label: {
                        HStack(spacing: 12) {
                            PaymentBadge(payment: p)
                            Text((p.name == "Cash" ? (pickup ? "Cash on collection" : "Cash on delivery") : p.name).loc)
                                .foregroundStyle(.primary)
                            Spacer()
                            Image(systemName: payment == p.name ? "checkmark.circle.fill" : "circle")
                                .foregroundStyle(payment == p.name ? Color.brand : .secondary)
                                .font(.title3)
                        }
                    }
                    .sensoryFeedback(.selection, trigger: payment)
                }
            }
            Section("Summary · \(store.cartCount) items") { TotalsRows(totals: totals) }
            Section {
                if !error.isEmpty {
                    Label(error.loc, systemImage: "exclamationmark.triangle.fill").foregroundStyle(.red).font(.subheadline)
                }
                Button(action: submit) {
                    Text("Place demo order · \(money(totals.total))")
                        .font(.headline).frame(maxWidth: .infinity, minHeight: 36)
                }
                .buttonStyle(.glassProminent)
                .controlSize(.large)
                .tint(.brand)
                .offset(x: shake % 2 == 0 ? 0 : 8)
                .animation(.spring(response: 0.12, dampingFraction: 0.3), value: shake)
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets())
            }
        }
        .navigationTitle("Checkout")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarVisibility(.hidden, for: .tabBar)
        .sensoryFeedback(.warning, trigger: shake)
        .onAppear {
            if name.isEmpty { name = savedName }
            if city.isEmpty { city = store.city }
        }
    }

    private func submit() {
        let validPhone = phone.range(of: #"^[+0-9 ()-]{7,20}$"#, options: .regularExpression) != nil
        if name.trimmingCharacters(in: .whitespaces).isEmpty || !validPhone
            || (!pickup && address.trimmingCharacters(in: .whitespaces).isEmpty) {
            withAnimation { error = pickup ? "Please add your name and a valid phone number." : "Please add your name, a valid phone number and a delivery address." }
            Task {
                for _ in 0..<4 { shake += 1; try? await Task.sleep(for: .milliseconds(70)) }
            }
            return
        }
        error = ""
        savedName = name
        withAnimation(.spring(duration: 0.5)) { placed = store.placeOrder(city: city, pickup: pickup, payment: payment) }
    }
}

private struct OrderSuccess: View {
    @Environment(Store.self) private var store
    let order: Order
    @State private var appear = false

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                Image(systemName: "checkmark")
                    .font(.system(size: 44, weight: .heavy))
                    .foregroundStyle(.white)
                    .frame(width: 110, height: 110)
                    .glassEffect(.regular.tint(.green), in: .circle)
                    .scaleEffect(appear ? 1 : 0.4)
                    .opacity(appear ? 1 : 0)
                    .padding(.top, 40)
                Text("A little something to look forward to".uppercased())
                    .font(.caption.weight(.heavy)).foregroundStyle(.secondary)
                Text("That’s a great find.").font(.largeTitle.weight(.heavy))
                Text("Your demo order is saved on this device.").foregroundStyle(.secondary)
                VStack(spacing: 6) {
                    Text("Order reference").font(.caption).foregroundStyle(.secondary)
                    Text(order.id).font(.title2.monospaced().bold()).textSelection(.enabled)
                    Text(money(order.total)).font(.headline).foregroundStyle(Color.brand)
                }
                .frame(maxWidth: .infinity)
                .padding(20)
                .glassEffect(.regular, in: .rect(cornerRadius: 24))
                Text("This is a preview. No real order was placed, no payment was collected, and no delivery will be arranged.")
                    .font(.footnote).foregroundStyle(.secondary).multilineTextAlignment(.center)
                VStack(spacing: 10) {
                    NavigationLink(value: Route.order(order.id)) {
                        Text("Track this order").frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.glassProminent).tint(.brand)
                    Button {
                        store.paths[.cart] = []
                        store.go(.home)
                    } label: { Text("Keep exploring").frame(maxWidth: .infinity) }
                    .buttonStyle(.glass)
                }
                .controlSize(.large)
                .fontWeight(.bold)
            }
            .padding(20)
        }
        .navigationBarBackButtonHidden()
        .sensoryFeedback(.success, trigger: appear)
        .onAppear { withAnimation(.spring(duration: 0.6, bounce: 0.5).delay(0.1)) { appear = true } }
    }
}

// MARK: Orders

struct OrdersView: View {
    @Environment(Store.self) private var store
    var body: some View {
        Group {
            if store.orders.isEmpty {
                ContentUnavailableView("No orders yet", systemImage: "shippingbox",
                                       description: Text("Your demo orders will show up here."))
            } else {
                List(store.orders) { o in
                    NavigationLink(value: Route.order(o.id)) {
                        HStack(spacing: 12) {
                            Image(systemName: o.step() == 3 ? "checkmark.circle.fill" : "shippingbox.fill")
                                .font(.title2).foregroundStyle(o.step() == 3 ? .green : Color.brand)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(o.id).font(.headline.monospaced())
                                Text(o.date, format: .dateTime.day().month().hour().minute())
                                    .font(.caption).foregroundStyle(.secondary)
                            }
                            Spacer()
                            VStack(alignment: .trailing, spacing: 2) {
                                Text(money(o.total)).font(.subheadline.bold()).monospacedDigit()
                                Text(Order.steps[o.step()].loc).font(.caption).foregroundStyle(.secondary)
                            }
                        }
                    }
                }
            }
        }
        .navigationTitle("Your demo orders")
    }
}

struct OrderDetailView: View {
    @Environment(Store.self) private var store
    let id: String

    var body: some View {
        if let order = store.orders.first(where: { $0.id.caseInsensitiveCompare(id) == .orderedSame }) {
            TimelineView(.periodic(from: .now, by: 5)) { ctx in
                let step = order.step(at: ctx.date)
                List {
                    Section {
                        ForEach(Array(Order.steps.enumerated()), id: \.offset) { i, title in
                            HStack(spacing: 14) {
                                Image(systemName: i <= step ? "checkmark" : "circle.dotted")
                                    .font(.subheadline.bold())
                                    .foregroundStyle(i <= step ? .white : .secondary)
                                    .frame(width: 34, height: 34)
                                    .glassEffect(i <= step ? .regular.tint(.brand) : .regular, in: .circle)
                                VStack(alignment: .leading) {
                                    Text(title.loc).fontWeight(i == step ? .bold : .regular)
                                    if i == step && i < 3 { Text("In progress").font(.caption).foregroundStyle(.secondary) }
                                }
                            }
                            .animation(.spring, value: step)
                        }
                    } header: {
                        Text("Status")
                    } footer: {
                        Text("Demo tracking moves one step every two minutes.")
                    }
                    Section("Items") {
                        ForEach(order.items, id: \.id) { line in
                            if let p = Catalog.product(line.id) {
                                NavigationLink(value: Route.product(p.id)) {
                                    HStack {
                                        ProductPhoto(name: p.image, radius: 10, padding: 4).frame(width: 44)
                                        Text(p.name).font(.subheadline).lineLimit(1)
                                        Spacer()
                                        Text("×\(line.qty)").foregroundStyle(.secondary)
                                    }
                                }
                            }
                        }
                    }
                    Section("Details") {
                        LabeledContent("Reference", value: order.id)
                        LabeledContent("Placed", value: order.date.formatted(date: .abbreviated, time: .shortened))
                        LabeledContent("Method", value: "\(store.tr(order.method)) · \(store.tr(order.city))")
                        LabeledContent("Payment", value: store.tr(order.payment))
                        LabeledContent { Text(money(order.total)).bold() } label: { Text("Total").bold() }
                    }
                    Section {
                        Button {
                            store.addSetup(order.items.flatMap { Array(repeating: $0.id, count: $0.qty) })
                        } label: {
                            Label("Buy it again", systemImage: "arrow.clockwise").frame(maxWidth: .infinity)
                        }
                    }
                }
            }
            .navigationTitle("Track order")
        } else {
            ContentUnavailableView("We couldn’t find that order", systemImage: "magnifyingglass",
                                   description: Text("Check the reference on your confirmation, like BM-XXXXXXX."))
        }
    }
}
