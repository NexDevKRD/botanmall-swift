import SwiftUI

/// First-launch sheet: Botan Mall serves Kurdish, Arabic and English shoppers, so ask once up front.
struct LanguagePicker: View {
    @Environment(Store.self) private var store

    var body: some View {
        VStack(spacing: 24) {
            Image("botan-mark").resizable().scaledToFit().frame(width: 72, height: 60)
                .padding(.top, 28)
            VStack(spacing: 6) {
                Text("Choose your language").font(.title2.weight(.heavy))
                Text("You can change it any time in Account.").font(.subheadline).foregroundStyle(.secondary)
            }
            .multilineTextAlignment(.center)
            VStack(spacing: 12) {
                ForEach([Language.ku, .ar, .en]) { lang in
                    Button {
                        withAnimation { store.language = lang }
                    } label: {
                        HStack {
                            Text(lang.label).font(.title3.bold())
                            Spacer()
                            if store.language == lang {
                                Image(systemName: "checkmark.circle.fill").foregroundStyle(Color.brand).font(.title3)
                            }
                        }
                        .padding(.horizontal, 20)
                        .frame(minHeight: 60)
                        .contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                    .background(Color(uiColor: .secondarySystemGroupedBackground), in: .rect(cornerRadius: 20))
                    .overlay(RoundedRectangle(cornerRadius: 20).stroke(store.language == lang ? Color.brand : .clear, lineWidth: 2))
                    .environment(\.layoutDirection, lang.direction)
                }
            }
            Spacer(minLength: 0)
            Button {
                store.chosenLanguage = true
            } label: {
                Text("Continue").font(.headline).frame(maxWidth: .infinity, minHeight: 36)
            }
            .buttonStyle(.glassProminent)
            .controlSize(.large)
            .tint(.brand)
        }
        .padding(24)
        .sensoryFeedback(.selection, trigger: store.language)
        .interactiveDismissDisabled()
        .presentationDetents([.large])
    }
}
