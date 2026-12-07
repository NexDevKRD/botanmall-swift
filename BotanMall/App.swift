import SwiftUI

@main
struct BotanMallApp: App {
    @State private var store = Store()

    var body: some Scene {
        WindowGroup {
            RootView().environment(store)
        }
    }
}

struct RootView: View {
    @Environment(Store.self) private var store

    var body: some View {
        @Bindable var store = store
        TabView(selection: store.tabSelection) {
            Tab("Home", systemImage: "house", value: AppTab.home) {
                NavigationStack(path: store.path(.home)) { HomeView().routes() }
            }
            Tab("Categories", systemImage: "square.grid.2x2", value: AppTab.categories) {
                NavigationStack(path: store.path(.categories)) { CategoriesView().routes() }
            }
            Tab("My cart", systemImage: "bag", value: AppTab.cart) {
                NavigationStack(path: store.path(.cart)) { CartView().routes() }
            }
            .badge(store.cartCount)
            Tab("Account", systemImage: "person.crop.circle", value: AppTab.account) {
                NavigationStack(path: store.path(.account)) { AccountView().routes() }
            }
            Tab("Search", systemImage: "magnifyingglass", value: AppTab.search, role: .search) {
                NavigationStack(path: store.path(.search)) { SearchView().routes() }
            }
        }
        .tabBarMinimizeBehavior(.onScrollDown)
        .tabViewBottomAccessory(isEnabled: !store.compare.isEmpty) { CompareAccessory() }
        .tint(.brand)
        .overlay(alignment: .top) { ToastView() }
        .sheet(isPresented: $store.showCompare) { CompareView() }
        .sheet(isPresented: Binding { !store.chosenLanguage } set: { _ in }) { LanguagePicker() }
        .preferredColorScheme(store.appearance.scheme)
        .environment(\.layoutDirection, store.language.direction)
        .environment(\.locale, store.language.locale)
        .onOpenURL { store.open($0) }
        #if DEBUG
        // `-open botanmall://product/4` launch argument, for previews and screenshots.
        .task { if let link = UserDefaults.standard.string(forKey: "open").flatMap(URL.init) { store.open(link) } }
        #endif
    }
}

struct CompareAccessory: View {
    @Environment(Store.self) private var store
    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "square.split.2x1").foregroundStyle(Color.brand)
            Text("\(store.compare.count) to compare")
                .font(.subheadline.weight(.semibold))
            Spacer()
            Button("Compare") { store.showCompare = true }.font(.subheadline.bold()).tint(.brand)
            Button { withAnimation { store.compare = [] } } label: { Image(systemName: "xmark") }
                .tint(.secondary)
                .accessibilityLabel("Clear comparison")
        }
        .padding(.horizontal, 16)
    }
}
