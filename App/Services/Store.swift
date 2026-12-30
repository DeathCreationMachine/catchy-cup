import Foundation
import StoreKit
import RevenueCat
import CatchyCore

/// Real StoreKit 2 purchases (verified transactions, a live update listener, restore) with RevenueCat
/// in observer mode for revenue analytics. Prices always come live from the App Store.
@MainActor
@Observable
final class Store {
    static let revenueCatKey = "appl_NvnrXNpzceMHLGzXJhqZrbXQbdD"
    private(set) var products: [String: StoreKit.Product] = [:]
    var busy: String? = nil
    var message: String? = nil
    /// Applies a verified product to the profile. Returns true when something new was granted.
    var grant: ((String) -> Void)?
    private var updates: Task<Void, Never>?
    private var handled: Set<UInt64> = Set((UserDefaults.standard.array(forKey: "cc.tx") as? [NSNumber] ?? []).map { $0.uint64Value })
    var demo = false

    func start() {
        guard !demo else { return }
        Purchases.logLevel = .warn
        Purchases.configure(with: Configuration.Builder(withAPIKey: Self.revenueCatKey)
            .with(purchasesAreCompletedBy: .myApp, storeKitVersion: .storeKit2)
            .build())
        updates = Task { @MainActor in
            for await result in StoreKit.Transaction.updates { await Store.handleStatic(result, store: self) }
        }
        Task { await loadProducts(); await refreshEntitlements() }
    }

    private static func handleStatic(_ r: StoreKit.VerificationResult<StoreKit.Transaction>, store: Store) async { await store.handle(r) }

    func loadProducts() async {
        guard !demo else { return }
        if let list = try? await StoreKit.Product.products(for: ProductID.all) {
            var map: [String: StoreKit.Product] = [:]
            for p in list { map[p.id] = p }
            products = map
        }
    }

    func price(_ id: String) -> String { products[id]?.displayPrice ?? ProductID.plannedPrice(id) }

    func buy(_ id: String) async {
        guard let product = products[id] else {
            message = L("store.unavailable", "The App Store isn't answering right now. Please try again in a moment.")
            await loadProducts(); return
        }
        busy = id; defer { busy = nil }
        Analytics.track("purchase_start", ["product": id])
        do {
            switch try await product.purchase() {
            case .success(let v):
                await handle(v)
                _ = try? await Purchases.shared.syncPurchases()
            case .userCancelled: Analytics.track("purchase_cancelled", ["product": id])
            case .pending: message = L("store.pending", "Your purchase is waiting for approval. It will be added automatically.")
            @unknown default: break
            }
        } catch {
            message = L("store.failed", "The purchase didn't go through and you were not charged.")
        }
    }

    func restore() async {
        busy = "restore"; defer { busy = nil }
        try? await AppStore.sync()
        let n = await refreshEntitlements()
        message = n > 0 ? L("store.restored", "Your purchases are back on this iPhone.") : L("store.none", "No previous purchases were found for this Apple Account.")
        Analytics.track("restore", ["count": n])
    }

    @discardableResult
    func refreshEntitlements() async -> Int {
        guard !demo else { return 0 }
        var n = 0
        for await r in StoreKit.Transaction.currentEntitlements {
            if case .verified(let t) = r, t.revocationDate == nil, ProductID.nonConsumables.contains(t.productID) {
                grant?(t.productID); n += 1
            }
        }
        return n
    }

    private func handle(_ r: StoreKit.VerificationResult<StoreKit.Transaction>) async {
        guard case .verified(let t) = r else { return }      // never grant unverified transactions
        if t.revocationDate == nil, !handled.contains(t.id) {
            handled.insert(t.id)
            UserDefaults.standard.set(handled.map { NSNumber(value: $0) }, forKey: "cc.tx")
            grant?(t.productID)
            Haptics.success(); Sound.play("unlock")
            let price = products[t.productID].map { NSDecimalNumber(decimal: $0.price).doubleValue } ?? 0
            Analytics.track("purchase_success", ["product": t.productID, "revenue": price])
            message = L("store.thanks", "Thank you! Your purchase has been added.")
        }
        await t.finish()
    }
}
