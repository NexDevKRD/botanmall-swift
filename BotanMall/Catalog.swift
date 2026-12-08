import SwiftUI

nonisolated struct Category: Identifiable, Hashable {
    let id: String
    let name: String
    let image: String
    let symbol: String
}

nonisolated struct Spec: Hashable {
    let key: String
    let value: String
}

nonisolated struct Product: Identifiable, Hashable {
    let id: Int
    let name: String
    let brand: String
    let category: String
    let image: String
    let price: Int
    let oldPrice: Int
    let tag: String
    let specs: [Spec]
    let description: String

    var rating: Double { [4.8, 4.7, 4.9, 4.6, 4.8][id % 5] }
    var reviews: Int { 18 + id * 7 }
    var stock: Int { id == 31 ? 0 : 4 + id % 9 }
    var discount: Int { Int((1 - Double(price) / Double(oldPrice)) * 100 + 0.5) }
    var categoryName: String { Catalog.categoryName(category) }

    static func == (a: Product, b: Product) -> Bool { a.id == b.id }
    func hash(into h: inout Hasher) { h.combine(id) }
}

nonisolated struct Setup: Identifiable {
    let id: String
    let name: String
    let title: String
    let blurb: String
    let products: [Int]
    let category: String
    let color: Color
}

nonisolated struct Payment: Identifiable, Hashable {
    let name: String
    let logo: String?
    var id: String { name }
}

nonisolated private func item(_ id: Int, _ name: String, _ brand: String, _ category: String, _ image: String,
                  _ price: Int, _ oldPrice: Int, _ tag: String, _ specs: [(String, String)], _ description: String) -> Product {
    Product(id: id, name: name, brand: brand, category: category, image: image, price: price, oldPrice: oldPrice,
            tag: tag, specs: specs.map { Spec(key: $0.0, value: $0.1) }, description: description)
}

// Sample catalog and prices mirrored from the web preview. Replace with verified inventory at integration.
nonisolated enum Catalog {
    static let categories: [Category] = [
        .init(id: "phones", name: "Mobiles & tablets", image: "cat-phones", symbol: "iphone"),
        .init(id: "tvs", name: "TV & audio", image: "cat-tvs", symbol: "tv"),
        .init(id: "appliances", name: "Home appliances", image: "cat-appliances", symbol: "refrigerator"),
        .init(id: "kitchen", name: "Kitchen & coffee", image: "coffee", symbol: "cup.and.saucer"),
        .init(id: "laptops", name: "Laptops & computing", image: "macbook", symbol: "laptopcomputer"),
        .init(id: "gaming", name: "Gaming", image: "console", symbol: "gamecontroller"),
        .init(id: "air", name: "Cooling & heating", image: "cat-air", symbol: "air.conditioner.horizontal"),
        .init(id: "personal", name: "Personal care", image: "dyson", symbol: "sparkles"),
    ]

    static let products: [Product] = [
        item(1, "AirPods Max wireless headphones", "Apple", "tvs", "headphones", 649000, 795000, "Bestseller",
             [("Color", "Silver"), ("Connectivity", "Bluetooth"), ("Noise cancellation", "Active"), ("Warranty", "1 year")],
             "Your own little world of sound. Rich, detailed audio meets soft ear cushions and beautifully simple controls."),
        item(2, "3000 Series XL air fryer", "Philips", "kitchen", "airfryer-small", 179000, 225000, "Great value",
             [("Capacity", "4.1 liters"), ("Power", "1,400 W"), ("Color", "Black"), ("Warranty", "1 year")],
             "Crispy favorites, less effort. Make everyday meals a little lighter with fast, even hot-air cooking."),
        item(3, "65″ A6 Series 4K smart TV", "Hisense", "tvs", "tv", 599000, 749000, "Hot deal",
             [("Display", "65-inch 4K UHD"), ("Smart platform", "Google TV"), ("HDR", "Dolby Vision"), ("Warranty", "1 year")],
             "Make movie night the best night. Enjoy a beautifully detailed 4K picture and all your favorite streaming apps."),
        item(4, "iPhone 13 Pro · 256GB", "Apple", "phones", "phone", 985000, 1125000, "Popular",
             [("Storage", "256 GB"), ("Color", "Graphite"), ("Display", "6.1-inch Super Retina XDR"), ("Warranty", "1 year")],
             "A brilliant camera system, a smooth ProMotion display, and performance that keeps up with your everyday."),
        item(5, "Mini Me capsule coffee machine", "Krups", "kitchen", "coffee", 149000, 195000, "Coffee favorite",
             [("Pressure", "15 bar"), ("Water tank", "0.8 liters"), ("System", "Dolce Gusto capsules"), ("Warranty", "1 year")],
             "A proper coffee moment, right at home. From your morning espresso to an afternoon latte, just choose your favorite capsule."),
        item(6, "VC 4 cordless vacuum cleaner", "Kärcher", "appliances", "vacuum", 259000, 329000, "Hot deal",
             [("Type", "Cordless stick vacuum"), ("Filtration", "HEPA"), ("Color", "Yellow / black"), ("Warranty", "1 year")],
             "A fresh start for every room. Lightweight, cordless cleaning that makes quick everyday tidy-ups feel effortless."),
        item(7, "MacBook Pro 14″ · 512GB", "Apple", "laptops", "macbook", 1899000, 2199000, "Bestseller",
             [("Memory", "16 GB"), ("Storage", "512 GB SSD"), ("Display", "14-inch Liquid Retina XDR"), ("Color", "Space gray")],
             "For work that goes further. A gorgeous display, powerful performance, and a design you can take anywhere."),
        item(8, "Airwrap Origin multi-styler", "Dyson", "personal", "dyson", 649000, 799000, "Trending",
             [("Technology", "Coanda airflow"), ("Heat control", "Intelligent"), ("Color", "Nickel / copper"), ("Warranty", "1 year")],
             "Your good hair day, made easier. Dry, curl, and shape with thoughtfully engineered airflow and controlled heat."),
        item(9, "Bespoke French door refrigerator", "Samsung", "appliances", "fridge", 1890000, 2190000, "Premium pick",
             [("Capacity", "21 cu. ft."), ("Color", "Clean black glass"), ("Cooling", "Triple cooling"), ("Warranty", "1 year")],
             "Beautiful from the outside. Thoughtful on the inside. Keep the whole family’s favorites organized and fresh."),
        item(10, "Air Fryer XXL", "Philips", "kitchen", "airfryer", 325000, 399000, "Family favorite",
             [("Capacity", "7.3 liters"), ("Power", "2,225 W"), ("Controls", "Digital"), ("Warranty", "1 year")],
             "Big meals, little effort. The spacious family-size basket gives your favorite recipes room to get deliciously crispy."),
        item(11, "Switch gaming console · Neon red", "Nintendo", "gaming", "console", 329000, 399000, "Hot deal",
             [("Type", "Hybrid gaming console"), ("Controllers", "Detachable Joy-Con"), ("Color", "Neon red / black"), ("Warranty", "1 year")],
             "From a quiet evening in to play on the go. Discover new worlds with a versatile console made for shared adventures."),
        item(12, "Vivobook 15 everyday laptop", "ASUS", "laptops", "laptop-asus", 699000, 849000, "Great value",
             [("Display", "15.6-inch FHD"), ("Memory", "8 GB"), ("Storage", "512 GB SSD"), ("Processor", "Intel Core i5")],
             "Ready for the next thing. A comfortable full-size laptop for busy workdays, study sessions, and everything between."),
        item(13, "HomePod mini smart speaker", "Apple", "tvs", "speaker", 149000, 179000, "Small but mighty",
             [("Color", "Space gray"), ("Connectivity", "Wi-Fi / Bluetooth"), ("Assistant", "Siri"), ("Warranty", "1 year")],
             "Room-filling sound in a beautifully compact speaker. Put your music, timers, and smart home controls within easy reach."),
        item(14, "Robot vacuum 2000 Series", "Philips", "appliances", "robot", 319000, 399000, "Smart living",
             [("Type", "Robot vacuum"), ("Control", "App control"), ("Color", "Black"), ("Warranty", "1 year")],
             "Come home to a cleaner floor. A helping hand for everyday dust and the corners you would rather skip."),
        item(15, "SC 2 EasyFix steam cleaner", "Kärcher", "appliances", "cleaner", 219000, 279000, "Great value",
             [("Type", "Steam cleaner"), ("Water tank", "1 liter"), ("Power", "1,500 W"), ("Warranty", "1 year")],
             "Freshen your home with the power of steam. A versatile cleaning companion for sealed floors and hard surfaces."),
        item(16, "Stainless steel electric kettle", "Fakir", "kitchen", "kettle", 49000, 65000, "Everyday essential",
             [("Capacity", "1.7 liters"), ("Material", "Stainless steel"), ("Auto shut-off", "Yes"), ("Warranty", "1 year")],
             "Your tea break starts here. A simple, dependable kettle with a comfortable handle and easy-pour spout."),
        item(17, "Watch Series 4 · GPS", "Apple", "phones", "watch", 249000, 299000, "Hot deal",
             [("Color", "Gold"), ("Connectivity", "GPS / Bluetooth"), ("Display", "Retina"), ("Warranty", "1 year")],
             "A little motivation on your wrist. Stay connected and make room for a healthier everyday."),
        item(18, "AirPods wireless earbuds", "Apple", "tvs", "airpods", 159000, 199000, "Bestseller",
             [("Type", "True wireless"), ("Connectivity", "Bluetooth"), ("Color", "White"), ("Warranty", "1 year")],
             "Simply effortless listening. Pop them in, connect, and bring your favorite soundtrack along."),
        item(19, "55″ Crystal UHD smart TV", "Samsung", "tvs", "tv-samsung", 729000, 859000, "New arrival",
             [("Display", "55-inch 4K UHD"), ("Smart platform", "Tizen"), ("Color", "Black"), ("Warranty", "1 year")],
             "Bring a little more cinema home with a crisp picture, elegant design, and easy access to your entertainment."),
        item(20, "55″ P8 Series QLED smart TV", "TCL", "tvs", "tv-tcl", 679000, 799000, "New arrival",
             [("Display", "55-inch QLED"), ("Smart platform", "Google TV"), ("HDR", "Dolby Vision"), ("Warranty", "1 year")],
             "Color that brings stories to life. Settle in for your favorite shows, beautifully presented on a big screen."),
        item(21, "Nitro V gaming laptop", "Acer", "gaming", "gaming-laptop", 1399000, 1599000, "Level up",
             [("Memory", "16 GB"), ("Storage", "512 GB SSD"), ("Display", "15.6-inch FHD"), ("Graphics", "NVIDIA GeForce RTX")],
             "A new home for your favorite worlds. Gaming-ready performance with a full-size display and responsive controls."),
        item(22, "ROG Strix Scope mechanical keyboard", "ASUS", "gaming", "keyboard", 169000, 219000, "Gamer favorite",
             [("Type", "Mechanical"), ("Lighting", "RGB"), ("Connectivity", "USB"), ("Layout", "96%")],
             "Make every keypress count. A compact gaming keyboard with satisfying switches and customizable lighting."),
        item(23, "TUF Gaming M3 Gen II mouse", "ASUS", "gaming", "mouse", 39000, 49000, "Great value",
             [("Sensor", "Optical"), ("Connectivity", "USB"), ("Color", "Black"), ("Warranty", "1 year")],
             "Precision you can feel. Lightweight, comfortable control for your everyday play."),
        item(24, "Redmi Buds 6 Play", "Xiaomi", "tvs", "earbuds", 29000, 39000, "Under 50,000",
             [("Type", "True wireless"), ("Connectivity", "Bluetooth"), ("Color", "Black"), ("Warranty", "1 year")],
             "Great sound that goes everywhere. A pocket-friendly pair of wireless earbuds for calls, music, and moments to yourself."),
        item(25, "Essential handheld garment steamer", "Philips", "appliances", "steamer", 59000, 79000, "Everyday essential",
             [("Type", "Handheld"), ("Power", "900 W"), ("Water tank", "85 ml"), ("Warranty", "1 year")],
             "A fresh look in no time. Give everyday outfits a quick refresh without setting up an ironing board."),
        item(26, "Steam generator iron", "Philips", "appliances", "iron", 189000, 239000, "Hot deal",
             [("Type", "Steam generator"), ("Soleplate", "Ceramic"), ("Color", "Blue / white"), ("Warranty", "1 year")],
             "Smooth out the everyday. Powerful steam and an easy-glide soleplate make light work of the laundry pile."),
        item(27, "Sapphire Luxe hair dryer", "Fakir", "personal", "hairdryer", 69000, 89000, "New arrival",
             [("Color", "Navy"), ("Heat settings", "3"), ("Cool shot", "Yes"), ("Warranty", "1 year")],
             "An easier start to your day. Choose your heat setting, style your way, and finish with a cool shot."),
        item(28, "Everyday countertop blender", "Moonlife", "kitchen", "blender", 45000, 59000, "Under 50,000",
             [("Type", "Jug blender"), ("Color", "White"), ("Controls", "Rotary dial"), ("Warranty", "1 year")],
             "From smoothies to sauces, make more of your fresh ingredients with a simple everyday blender."),
        item(29, "45W dual fast wall charger", "UR Power", "phones", "charger", 29000, 39000, "Everyday essential",
             [("Output", "45 W"), ("Ports", "USB-C / USB-A"), ("Color", "White"), ("Warranty", "1 year")],
             "A little less waiting around. Keep your daily devices powered with a compact dual-port charger."),
        item(30, "10,000mAh magnetic power bank", "UR Power", "phones", "powerbank", 45000, 59000, "Travel ready",
             [("Capacity", "10,000 mAh"), ("Output", "22.5 W"), ("Connector", "USB-C"), ("Warranty", "1 year")],
             "More power for wherever life takes you. A compact backup battery that slips easily into your bag."),
        item(31, "Split air conditioner · 18,000 BTU", "Gree", "air", "cat-air", 799000, 949000, "Seasonal favorite",
             [("Capacity", "18,000 BTU"), ("Type", "Split air conditioner"), ("Modes", "Cooling / heating"), ("Warranty", "1 year")],
             "A more comfortable home, all year round. Efficient cooling and heating with easy everyday controls."),
        item(32, "Inverter air conditioner · 12,000 BTU", "Samsung", "air", "cat-air", 649000, 799000, "Energy saver",
             [("Capacity", "12,000 BTU"), ("Compressor", "Inverter"), ("Modes", "Cooling / heating"), ("Warranty", "1 year")],
             "Set the perfect temperature and settle in. Quiet, dependable comfort for your favorite room."),
        item(33, "Side-by-side refrigerator · 519L", "Hisense", "appliances", "fridge-silver", 699000, 849000, "Bestseller",
             [("Capacity", "519 liters"), ("Cooling", "Total No Frost"), ("Color", "Silver"), ("Warranty", "1 year")],
             "Room for the whole week’s shopping. Plenty of space, steady cooling and a clean, modern finish."),
        item(34, "43″ A4 Series smart TV", "Hisense", "tvs", "tv", 329000, 399000, "Great value",
             [("Display", "43-inch Full HD"), ("Smart platform", "VIDAA"), ("Sound", "Dolby Audio"), ("Warranty", "1 year")],
             "A bright, simple smart TV for any room. Your favorite shows and apps, ready in seconds."),
        item(35, "Inverter air conditioner · 24,000 BTU", "Hisense", "air", "cat-air", 999000, 1199000, "Energy saver",
             [("Capacity", "24,000 BTU"), ("Compressor", "Inverter"), ("Modes", "Cooling / heating"), ("Warranty", "1 year")],
             "Big-room comfort that sips power. Strong cooling in summer, gentle warmth in winter."),
        item(36, "Steam iron · 2,400 W", "Fakir", "appliances", "iron", 39000, 52000, "Everyday essential",
             [("Power", "2,400 W"), ("Soleplate", "Ceramic"), ("Color", "Blue"), ("Warranty", "1 year")],
             "Smooth shirts in fewer strokes. Strong steam and a gliding soleplate for quick mornings."),
        item(37, "Bagless vacuum cleaner", "Fakir", "appliances", "vacuum", 119000, 149000, "Hot deal",
             [("Power", "800 W"), ("Capacity", "2 liters"), ("Filter", "HEPA"), ("Warranty", "1 year")],
             "Strong suction, no bags to buy. Empty the bin in one click and get back to your day."),
        item(38, "Power blender · 1.5L", "Fakir", "kitchen", "blender", 59000, 75000, "New arrival",
             [("Power", "1,000 W"), ("Capacity", "1.5 liters"), ("Speeds", "2 + turbo"), ("Warranty", "1 year")],
             "Soups, smoothies and sauces in seconds. Blend, crush and mix with one easy jug."),
    ]

    static let brands = ["Hisense", "Fakir", "Samsung", "Apple", "Sony", "LG", "Dyson", "Philips", "DeLonghi", "ASUS"]
    static let allBrands = Array(Set(products.map(\.brand))).sorted()

    static let payments: [Payment] = [
        .init(name: "FIB", logo: "fib"), .init(name: "NassPay", logo: "nasspay"),
        .init(name: "FastPay", logo: "fastpay"), .init(name: "Qi Card", logo: "qi"),
        .init(name: "ZainCash", logo: "zaincash"), .init(name: "Cash", logo: nil),
    ]

    static let cities = ["Erbil", "Sulaymaniyah", "Duhok", "Baghdad", "Mosul", "Kirkuk", "Basra"]

    static let setups: [Setup] = [
        .init(id: "coffee", name: "The coffee corner", title: "Your morning, made.",
              blurb: "Coffee, kettle and blender for a slow start.", products: [5, 16, 28], category: "kitchen",
              color: Color(red: 0.92, green: 0.87, blue: 0.80)),
        .init(id: "cinema", name: "Movie night in", title: "Bring the big night home.",
              blurb: "Big screen, big sound, best seat at home.", products: [3, 13, 1], category: "tvs",
              color: Color(red: 0.79, green: 0.87, blue: 0.97)),
        .init(id: "gaming", name: "The gaming desk", title: "Make room for your next level.",
              blurb: "Console, controller and headset in one go.", products: [21, 22, 23], category: "gaming",
              color: Color(red: 0.87, green: 0.85, blue: 0.94)),
    ]

    static let faqs: [(String, String)] = [
        ("Is this a live store?", "This is a complete preview of Botan Mall. Products, prices, ratings, availability, and store policies are sample content. No real orders or payments are processed."),
        ("Where do you deliver?", "The preview includes delivery to Erbil, Sulaymaniyah, Duhok, Baghdad, Mosul, Kirkuk, and Basra. The sample delivery fee is 5,000 IQD, free for a basket of 100,000 IQD or more."),
        ("How can I pay?", "Pay with FIB, NassPay, FastPay, Qi Card, ZainCash, or cash on delivery or collection. In this preview no payment is taken."),
        ("Can I return a product?", "The sample policy allows a return request within 7 days for unused items in their original packaging."),
        ("How do I track an order?", "Place a demo order from checkout, then open Track order with the reference on the confirmation screen."),
        ("What happens to my information?", "Your cart, favorites, settings and demo orders stay on this device. Checkout contact details are not saved. Nothing is sent to a server."),
    ]

    static let byID = Dictionary(uniqueKeysWithValues: products.map { ($0.id, $0) })
    static func product(_ id: Int) -> Product? { byID[id] }
    static func categoryName(_ id: String) -> String { categories.first { $0.id == id }?.name ?? "All products" }
}
