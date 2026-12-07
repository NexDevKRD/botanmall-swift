import SwiftUI

// MARK: Brands

struct BrandsView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Text("Discover trusted brands for all the things you love to do.")
                    .foregroundStyle(.secondary)
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: 12)], spacing: 12) {
                    ForEach(Catalog.allBrands, id: \.self) { b in
                        NavigationLink(value: Route.catalog(Filter(brands: [b]), b)) { tile(b) }
                            .buttonStyle(.plain)
                    }
                }
            }
            .padding(16)
        }
        .background(Color.canvas)
        .navigationTitle("Brands")
    }

    private func tile(_ brand: String) -> some View {
        let count = Catalog.products.count { $0.brand == brand }
        return VStack(spacing: 10) {
            Group {
                if Catalog.brands.contains(brand) {
                    BundleImage(name: "brand-\(brand.lowercased())").padding(.horizontal, 18)
                } else {
                    Text(brand).font(.title3.weight(.heavy)).foregroundStyle(.black)
                }
            }
            .frame(height: 56)
            .frame(maxWidth: .infinity)
            .background(.white, in: .rect(cornerRadius: 16))
            HStack {
                Text("\(count) products").font(.caption).foregroundStyle(.secondary)
                Spacer()
                Image(systemName: "chevron.forward").font(.caption.bold()).foregroundStyle(Color.brand)
            }
        }
        .padding(10)
        .background(Color(uiColor: .secondarySystemGroupedBackground), in: .rect(cornerRadius: 22))
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(brand), \(count) products")
    }
}

// MARK: Help and store info

nonisolated enum InfoPage: String, CaseIterable, Identifiable, Hashable {
    case help, delivery, returns, contact, about, privacy, terms
    var id: String { rawValue }

    var name: String {
        switch self {
        case .help: "Shopping help"
        case .delivery: "Delivery & collection"
        case .returns: "Returns & warranty"
        case .contact: "Get in touch"
        case .about: "About Botan Mall"
        case .privacy: "Privacy"
        case .terms: "Terms of use"
        }
    }

    var title: String {
        switch self {
        case .help: "A little help goes a long way."
        case .delivery: "From our mall to your door."
        case .returns: "Shop with a little peace of mind."
        case .contact: "Let’s talk about your everyday."
        case .about: "A little more about Botan."
        case .privacy: "Your privacy feels right at home."
        case .terms: "The little details matter."
        }
    }

    var symbol: String {
        switch self {
        case .help: "questionmark.circle"
        case .delivery: "shippingbox"
        case .returns: "arrow.uturn.backward.circle"
        case .contact: "bubble.left.and.text.bubble.right"
        case .about: "info.circle"
        case .privacy: "hand.raised"
        case .terms: "doc.text"
        }
    }

    /// Indexes into `Catalog.faqs` shown on each FAQ page, same as the web.
    var faqs: [Int] {
        switch self {
        case .delivery: [1, 2, 4]
        case .returns: [0, 3]
        default: Array(Catalog.faqs.indices)
        }
    }
}

struct InfoView: View {
    let page: InfoPage

    var body: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Your home. Your tech. Your mall.").font(.caption.weight(.heavy)).foregroundStyle(Color.brand)
                    Text(page.title.loc).font(.title2.weight(.heavy))
                }
                .padding(.vertical, 4)
            }
            switch page {
            case .about: about
            case .contact: ContactForm()
            case .privacy: paragraphs([
                "This preview runs on your device. Product images ship inside the app; there are no analytics, advertising trackers or store API calls.",
                "The app keeps your cart, favorites, comparison list, recent searches and viewed products, language, delivery city, display name and demo orders on this iPhone. It does not store passwords or payment details.",
                "Delete the app or use Account › Reset demo data to remove everything.",
            ])
            case .terms: paragraphs([
                "This app is a demonstration. All prices, discounts, ratings, stock levels, warranties, delivery times and financing examples are illustrative and are not a live offer.",
                "Checkout creates a demo record on this device only. It does not charge money, reserve stock or request shipment.",
                "Product photography and brand marks remain the property of their owners.",
            ])
            case .help, .delivery, .returns:
                Section {
                    ForEach(page.faqs, id: \.self) { i in
                        DisclosureGroup(Catalog.faqs[i].0.loc) {
                            Text(Catalog.faqs[i].1.loc).font(.subheadline).foregroundStyle(.secondary)
                        }
                    }
                }
                Section {
                    NavigationLink(value: Route.info(.contact)) {
                        Label("A little more help", systemImage: "headphones")
                    }
                }
            }
        }
        .navigationTitle(page.name.loc)
        .navigationBarTitleDisplayMode(.inline)
    }

    private var about: some View {
        Section {
            Text("A first coffee. A favorite movie. A home that feels just right. Botan Mall brings the things you need and the things you love together in one place.")
            Label { Text("Made for your everyday. Useful finds for real homes.") } icon: {
                Image(systemName: "heart.fill").foregroundStyle(Color.deal)
            }
            Label { Text("Good brands, good company. Familiar names, thoughtfully chosen.") } icon: {
                Image(systemName: "checkmark.shield.fill").foregroundStyle(Color.brand)
            }
        } footer: {
            Text("Botan Mall concept app. Brand copy and all store details are for preview.")
        }
    }

    private func paragraphs(_ items: [String]) -> some View {
        Section { ForEach(items, id: \.self) { Text($0.loc).font(.subheadline) } }
    }
}

private struct ContactForm: View {
    @Environment(Store.self) private var store
    @State private var name = ""
    @State private var email = ""
    @State private var topic = "Product advice"
    @State private var message = ""
    @State private var sent = 0

    private var valid: Bool {
        !name.trimmingCharacters(in: .whitespaces).isEmpty
            && email.contains("@") && email.contains(".")
            && message.trimmingCharacters(in: .whitespacesAndNewlines).count >= 10
    }

    var body: some View {
        Section {
            TextField("Your name", text: $name).textContentType(.name)
            TextField("Email address", text: $email)
                .textContentType(.emailAddress).keyboardType(.emailAddress)
                .textInputAutocapitalization(.never).autocorrectionDisabled()
            Picker("Topic", selection: $topic) {
                ForEach(["Product advice", "Delivery question", "Returns & warranty", "Something else"], id: \.self) { Text($0.loc) }
            }
            TextField("Tell us a little more… (10+ characters)", text: $message, axis: .vertical)
                .lineLimit(4...8)
                .onChange(of: message) { if message.count > 2000 { message = String(message.prefix(2000)) } }
        } header: {
            Text("A good conversation starts here.")
        } footer: {
            Text("Preview form. Your message won’t be sent.")
        }
        Section {
            Button {
                store.notify("Contact form preview complete. No message was sent.")
                name = ""; email = ""; message = ""; sent += 1
            } label: {
                Label("Preview message", systemImage: "paperplane.fill").frame(maxWidth: .infinity)
            }
            .disabled(!valid)
            .sensoryFeedback(.success, trigger: sent)
        }
    }
}

// MARK: Installments

struct InstallmentsView: View {
    @Environment(Store.self) private var store
    @State private var amount = 500_000
    @State private var months = 10

    var body: some View {
        let clamped = min(10_000_000, max(0, amount))
        let monthly = Int((Double(clamped) / Double(months)).rounded(.up))
        Form {
            Section {
                VStack(spacing: 8) {
                    Image(systemName: "creditcard.fill").font(.largeTitle).foregroundStyle(Color.brand)
                    Text("A little now. A little later.").font(.title3.weight(.heavy))
                    Text("Explore how a purchase could be split into monthly payments.")
                        .font(.subheadline).foregroundStyle(.secondary).multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
            }
            Section("Purchase amount (IQD)") {
                TextField("Amount", value: $amount, format: .number).keyboardType(.numberPad).font(.title3.bold())
                Slider(value: Binding { Double(clamped) } set: { amount = Int($0 / 10_000) * 10_000 },
                       in: 10_000...10_000_000)
                    .tint(.brand)
                Picker("Months", selection: $months) {
                    ForEach([3, 6, 10, 12], id: \.self) { Text("\($0)").tag($0) }
                }
                .pickerStyle(.segmented)
            }
            Section {
                VStack(spacing: 4) {
                    Text("Illustrative monthly payment").font(.caption).foregroundStyle(.secondary)
                    Text(money(monthly))
                        .font(.largeTitle.bold()).monospacedDigit().foregroundStyle(Color.brand)
                        .contentTransition(.numericText())
                        .animation(.snappy, value: monthly)
                    Text("× \(months) months").font(.subheadline).foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
            } footer: {
                Text("Calculator only. Assumes no fees or interest. Financing is not connected; provider approval, fees and terms apply.")
            }
            Section {
                Button {
                    store.go(.home, [.catalog(Filter(maxPrice: max(10_000, clamped)), "Within your budget")])
                } label: {
                    Label("Find your next upgrade", systemImage: "sparkle.magnifyingglass").frame(maxWidth: .infinity)
                }
            }
        }
        .navigationTitle("Installments")
        .navigationBarTitleDisplayMode(.inline)
    }
}
