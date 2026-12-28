import SwiftUI
import StoreKit

@MainActor
struct PaywallView: View {
    @EnvironmentObject private var subscriptions: SubscriptionManager
    @Environment(\.dismiss) private var dismiss
    @State private var selectedID = SubscriptionManager.yearlyID

    private let accent = Color(red: 0.13, green: 0.49, blue: 0.46)
    private let heroBG = Color(red: 0.07, green: 0.17, blue: 0.23)

    private var selectedProduct: Product? {
        subscriptions.products.first { $0.id == selectedID }
    }

    private var showsFreeTrial: Bool {
        selectedID == SubscriptionManager.yearlyID &&
        (subscriptions.yearlyTrialEligible || subscriptions.products.isEmpty)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    headerCard
                    featuresCard
                    if subscriptions.isPro {
                        activeProBanner
                    } else {
                        plansSection
                        ctaSection
                        legalDisclosure
                    }
                    footerLinks
                }
                .padding(16)
            }
            .background(Color(uiColor: .systemGroupedBackground))
            .navigationTitle("TravelMap Studio Pro")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                        .accessibilityIdentifier("closePaywallButton")
                }
            }
            .task {
                if subscriptions.products.isEmpty {
                    await subscriptions.loadProducts()
                }
                if selectedProduct == nil, let first = subscriptions.products.first {
                    selectedID = first.id
                }
            }
            .onChange(of: subscriptions.isPro) { _, isPro in
                if isPro { dismiss() }
            }
            .alert("TravelMap Studio Pro", isPresented: Binding(
                get: { subscriptions.statusMessage != nil },
                set: { if !$0 { subscriptions.statusMessage = nil } }
            )) {
                Button("OK") { subscriptions.statusMessage = nil }
            } message: {
                Text(subscriptions.statusMessage ?? "")
            }
        }
    }

    private var headerCard: some View {
        VStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [Color(red: 0.16, green: 0.62, blue: 0.56), Color(red: 0.08, green: 0.34, blue: 0.42)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 54, height: 54)
                Image(systemName: "sparkles")
                    .font(.system(size: 26, weight: .semibold))
                    .foregroundStyle(.white)
            }
            Text("TravelMap Studio Pro")
                .font(.title2.bold())
                .foregroundStyle(.white)
                .multilineTextAlignment(.center)
            Text("Unlock every map style, longer routes and wide or square HD exports.")
                .font(.subheadline)
                .foregroundStyle(.white.opacity(0.82))
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 16)
        .padding(.horizontal, 18)
        .background(heroBG, in: RoundedRectangle(cornerRadius: 24))
    }

    private var featuresCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            featureRow(icon: "paintpalette.fill", title: "All map styles", detail: "Postcard and Sunset themes in addition to Midnight.")
            featureRow(icon: "timer", title: "Longer 20 s and 30 s routes", detail: "Give multi-stop trips room to breathe.")
            featureRow(icon: "aspectratio.fill", title: "Wide 16:9 and Square 1:1 HD", detail: "Export for YouTube, feeds and presentations.")
            featureRow(icon: "lock.shield.fill", title: "100% on-device and ad-free", detail: "No account, no tracking, no watermarks.")
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 18))
    }

    private func featureRow(icon: String, title: LocalizedStringKey, detail: LocalizedStringKey) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(accent)
                .frame(width: 28, height: 28)
                .background(accent.opacity(0.14), in: RoundedRectangle(cornerRadius: 8))
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.subheadline.weight(.semibold))
                Text(detail).font(.caption).foregroundStyle(.secondary)
            }
        }
    }

    private var activeProBanner: some View {
        HStack(spacing: 12) {
            Image(systemName: "checkmark.seal.fill")
                .font(.title2)
                .foregroundStyle(accent)
            VStack(alignment: .leading, spacing: 2) {
                Text("TravelMap Studio Pro is active")
                    .font(.headline)
                Text("All styles, durations and HD export formats are unlocked.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
        }
        .padding(16)
        .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 18))
    }

    private var plansSection: some View {
        VStack(spacing: 12) {
            if !subscriptions.products.isEmpty {
                ForEach(subscriptions.products, id: \.id) { product in
                    planCard(
                        id: product.id,
                        title: product.id == SubscriptionManager.yearlyID
                            ? String(localized: "Yearly")
                            : String(localized: "Monthly"),
                        priceLine: product.id == SubscriptionManager.yearlyID
                            ? String(format: String(localized: "%@ / year"), product.displayPrice)
                            : String(format: String(localized: "%@ / month"), product.displayPrice),
                        badge: product.id == SubscriptionManager.yearlyID
                            ? String(localized: "Best value")
                            : nil,
                        trialNote: (product.id == SubscriptionManager.yearlyID && subscriptions.yearlyTrialEligible)
                            ? String(localized: "7-day free trial for eligible subscribers")
                            : nil
                    )
                }
            } else {
                planCard(
                    id: SubscriptionManager.yearlyID,
                    title: String(localized: "Yearly"),
                    priceLine: String(format: String(localized: "%@ / year"), "€24.99"),
                    badge: String(localized: "Best value"),
                    trialNote: String(localized: "7-day free trial for eligible subscribers")
                )
                planCard(
                    id: SubscriptionManager.monthlyID,
                    title: String(localized: "Monthly"),
                    priceLine: String(format: String(localized: "%@ / month"), "€4.99"),
                    badge: nil,
                    trialNote: nil
                )
                HStack(spacing: 8) {
                    if subscriptions.isLoading {
                        ProgressView().controlSize(.small)
                        Text("Loading App Store plans…")
                            .font(.caption).foregroundStyle(.secondary)
                    } else {
                        Text("Live App Store prices are currently unavailable.")
                            .font(.caption).foregroundStyle(.secondary)
                        Button("Retry") {
                            Task { await subscriptions.loadProducts() }
                        }
                        .font(.caption.weight(.semibold))
                    }
                }
                .padding(.top, 2)
            }
        }
    }

    private func planCard(id: String, title: String, priceLine: String, badge: String?, trialNote: String?) -> some View {
        let isSelected = selectedID == id
        return Button {
            selectedID = id
        } label: {
            HStack(alignment: .center, spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 8) {
                        Text(title).font(.headline)
                        if let badge {
                            Text(badge)
                                .font(.caption2.weight(.bold))
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background(accent.opacity(0.16), in: Capsule())
                                .foregroundStyle(accent)
                        }
                    }
                    Text(priceLine)
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(.primary)
                    if let trialNote {
                        Text(trialNote)
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(accent)
                    }
                }
                Spacer()
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundStyle(isSelected ? accent : Color.secondary)
            }
            .padding(13)
            .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16))
            .overlay {
                RoundedRectangle(cornerRadius: 18)
                    .stroke(isSelected ? accent : Color.secondary.opacity(0.2), lineWidth: isSelected ? 2 : 1)
            }
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(id == SubscriptionManager.yearlyID ? "yearlyPlanButton" : "monthlyPlanButton")
    }

    private var ctaSection: some View {
        VStack(spacing: 10) {
            if let product = selectedProduct {
                if showsFreeTrial {
                    Text(String(format: String(localized: "7 days free, then %@ / year"), product.displayPrice))
                        .font(.subheadline.weight(.semibold))
                        .multilineTextAlignment(.center)
                }
                Button {
                    Task { await subscriptions.purchase(product) }
                } label: {
                    HStack {
                        if subscriptions.isBusy {
                            ProgressView().tint(.white)
                        } else {
                            Text(showsFreeTrial ? "Start 7-Day Free Trial" : "Subscribe")
                        }
                    }
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 15)
                    .background(accent, in: RoundedRectangle(cornerRadius: 16))
                    .foregroundStyle(.white)
                }
                .disabled(subscriptions.isBusy)
                .accessibilityIdentifier("subscribeButton")
            } else {
                Button {
                    Task { await subscriptions.loadProducts() }
                } label: {
                    Text("Load Subscription Plans")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 15)
                        .background(accent, in: RoundedRectangle(cornerRadius: 16))
                        .foregroundStyle(.white)
                }
                .disabled(subscriptions.isLoading || subscriptions.isBusy)
                .accessibilityIdentifier("subscribeButton")
            }

            Button("Continue with Free") { dismiss() }
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .padding(.top, 2)
        }
    }

    private var legalDisclosure: some View {
        Text("TravelMap Studio Pro is an auto-renewable subscription (Monthly or Yearly). Payment is charged to your Apple Account at confirmation of purchase, or when the 7-day free trial ends for eligible yearly subscribers. Subscriptions renew automatically unless canceled at least 24 hours before the end of the current period. Manage or cancel anytime in Apple Account Settings.")
            .font(.caption2)
            .foregroundStyle(.secondary)
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
    }

    private var footerLinks: some View {
        VStack(spacing: 10) {
            Button("Restore Purchases") {
                Task { await subscriptions.restore() }
            }
            .font(.footnote.weight(.semibold))
            .disabled(subscriptions.isBusy)
            .accessibilityIdentifier("restorePurchasesButton")

            HStack(spacing: 8) {
                Link("Privacy Policy", destination: StudioLinks.privacy)
                Text("·").foregroundStyle(.secondary)
                Link("Terms of Use", destination: StudioLinks.terms)
            }
            .font(.footnote)
        }
        .padding(.bottom, 8)
    }
}
