import Foundation
import StoreKit
import Combine

@MainActor
final class SubscriptionManager: ObservableObject {
    static let yearlyID = "travelmap_pro_yearly"
    static let monthlyID = "travelmap_pro_monthly"
    static let productIDs = [yearlyID, monthlyID]

    @Published private(set) var products: [Product] = []
    @Published private(set) var isPro = false
    @Published private(set) var isLoading = false
    @Published private(set) var isBusy = false
    @Published private(set) var yearlyTrialEligible = false
    @Published var statusMessage: String?

    private var updatesTask: Task<Void, Never>?

    init() {
        updatesTask = Task { [weak self] in
            for await result in Transaction.updates {
                guard let self, !Task.isCancelled else { break }
                if case .verified(let transaction) = result,
                   Self.productIDs.contains(transaction.productID) {
                    await self.refreshEntitlements()
                    await transaction.finish()
                }
            }
        }
    }

    deinit {
        updatesTask?.cancel()
    }

    func start() async {
        await refreshEntitlements()
        await loadProducts()
    }

    func refreshEntitlements() async {
        var active = false
        for await result in Transaction.currentEntitlements {
            if case .verified(let transaction) = result,
               Self.productIDs.contains(transaction.productID),
               transaction.revocationDate == nil,
               !transaction.isUpgraded {
                active = true
            }
        }
        isPro = active
    }

    func loadProducts() async {
        guard !isLoading else { return }
        isLoading = true
        defer { isLoading = false }
        do {
            let loaded = try await Product.products(for: Self.productIDs)
            products = loaded.sorted { lhs, rhs in
                lhs.id == Self.yearlyID && rhs.id != Self.yearlyID
            }
            if let yearly = products.first(where: { $0.id == Self.yearlyID })?.subscription,
               let offer = yearly.introductoryOffer,
               offer.paymentMode == .freeTrial,
               (offer.period.unit == .day && offer.period.value == 7) ||
               (offer.period.unit == .week && offer.period.value == 1) {
                yearlyTrialEligible = await yearly.isEligibleForIntroOffer
            } else {
                yearlyTrialEligible = false
            }
        } catch {
            statusMessage = String(localized: "Subscription plans could not be loaded. Please try again.")
        }
    }

    func purchase(_ product: Product) async {
        guard !isBusy else { return }
        isBusy = true
        defer { isBusy = false }
        do {
            switch try await product.purchase() {
            case .success(let verification):
                guard case .verified(let transaction) = verification else {
                    statusMessage = String(localized: "Purchase could not be verified.")
                    return
                }
                await refreshEntitlements()
                await transaction.finish()
            case .pending:
                statusMessage = String(localized: "Purchase is pending approval.")
            case .userCancelled:
                break
            @unknown default:
                statusMessage = String(localized: "Purchase could not be verified.")
            }
        } catch {
            statusMessage = String(localized: "Purchase could not be completed. Please try again.")
        }
    }

    func restore() async {
        guard !isBusy else { return }
        isBusy = true
        defer { isBusy = false }
        do {
            try await AppStore.sync()
            await refreshEntitlements()
            statusMessage = isPro
                ? String(localized: "Purchases restored.")
                : String(localized: "No active subscription found.")
        } catch {
            statusMessage = String(localized: "Restore failed. Please try again.")
        }
    }

    func canUse(theme: StudioTheme) -> Bool {
        isPro || !theme.isProOnly
    }

    func canUse(format: StudioFormat) -> Bool {
        isPro || !format.isProOnly
    }

    func canUse(duration: Int) -> Bool {
        isPro || !Trip.isProDuration(duration)
    }

    func requiresPro(for trip: Trip) -> Bool {
        !canUse(theme: trip.theme) || !canUse(format: trip.format) || !canUse(duration: trip.duration)
    }
}
