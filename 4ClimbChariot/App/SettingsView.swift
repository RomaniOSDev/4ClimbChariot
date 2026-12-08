import StoreKit
import SwiftUI
import UIKit

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var showsLinkError = false

    var body: some View {
        ZStack {
            AppBackgroundView(colors: [OlympusPalette.navy], biome: .summit)
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Button(action: { dismiss() }) {
                        Label("Ascent", systemImage: "chevron.left")
                    }
                    .buttonStyle(BronzeButtonStyle())

                    Text("Settings")
                        .font(.system(.largeTitle, design: .serif).weight(.bold))
                        .accessibilityAddTraits(.isHeader)
                    Button(action: rateApp) {
                        row("Rate us", icon: "star", detail: "star.fill")
                    }
                    .buttonStyle(BronzeButtonStyle(prominent: true))

                    Button {
                        open(AppLinks.privacyPolicy)
                    } label: {
                        row("Privacy Policy", icon: "hand.raised")
                    }
                    .buttonStyle(BronzeButtonStyle())

                    Button {
                        open(AppLinks.terms)
                    } label: {
                        row("Terms of Use", icon: "doc.text")
                    }
                    .buttonStyle(BronzeButtonStyle())
                }
                .foregroundStyle(OlympusPalette.marble)
                .frame(maxWidth: 520, alignment: .leading)
                .padding(20)
                .frame(maxWidth: .infinity)
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        .hidesTabBar()
        .alert("Couldn’t open the link", isPresented: $showsLinkError) {
            Button("OK", role: .cancel) {}
        }
    }

    private func row(_ title: String, icon: String, detail: String = "arrow.up.right") -> some View {
        HStack {
            Label(title, systemImage: icon)
            Spacer()
            Image(systemName: detail)
                .accessibilityHidden(true)
        }
    }

    private func open(_ address: String) {
        if let url = URL(string: address) {
            UIApplication.shared.open(url) { opened in
                showsLinkError = !opened
            }
        }
    }

    private func rateApp() {
        if let windowScene = UIApplication.shared.connectedScenes.first(where: { $0.activationState == .foregroundActive }) as? UIWindowScene {
            SKStoreReviewController.requestReview(in: windowScene)
        }
    }
}
