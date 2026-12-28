import Foundation
import StoreKit

/// Clean StoreKit 2 Non-Consumable full-game unlock.
/// ZERO ads, ZERO consumables, ZERO pay-to-win items.
@MainActor
final class StoreManager: ObservableObject {
    static let fullGameProductID = "com.bokki.gagagaga.fullgame"

    @Published private(set) var fullGameProduct: Product?
    @Published private(set) var isFullGameUnlocked: Bool = false
    @Published private(set) var isLoading: Bool = false
    @Published private(set) var statusMessage: String = ""

    private var updatesTask: Task<Void, Never>?
    private var onUnlockChanged: ((Bool) -> Void)?

    init(initialUnlocked: Bool = false, onUnlockChanged: ((Bool) -> Void)? = nil) {
        self.isFullGameUnlocked = initialUnlocked
        self.onUnlockChanged = onUnlockChanged
        startTransactionListener()
        Task { await refreshEntitlements() }
    }

    deinit {
        updatesTask?.cancel()
    }

    var displayPriceText: String {
        fullGameProduct?.displayPrice ?? "₩6,600"
    }

    func loadProducts() async {
        isLoading = true
        defer { isLoading = false }
        do {
            let products = try await Product.products(for: [Self.fullGameProductID])
            fullGameProduct = products.first(where: { $0.id == Self.fullGameProductID && $0.type == .nonConsumable })
            if fullGameProduct == nil {
                statusMessage = "상품 정보를 불러올 수 없습니다. 잠시 후 다시 시도해 주세요."
            } else {
                statusMessage = ""
            }
        } catch {
            statusMessage = "스토어 연결을 확인해 주세요."
        }
    }

    @discardableResult
    func purchaseFullGame() async -> Bool {
        if fullGameProduct == nil {
            await loadProducts()
        }
        guard let product = fullGameProduct else {
            statusMessage = "상품 정보를 찾지 못했습니다."
            return false
        }
        isLoading = true
        statusMessage = "결제를 확인하는 중..."
        defer { isLoading = false }

        do {
            let result = try await product.purchase()
            switch result {
            case .success(let verification):
                let tx = try checkVerified(verification)
                if tx.productID == Self.fullGameProductID && tx.revocationDate == nil {
                    setUnlocked(true)
                    statusMessage = "본편이 영구 해금되었습니다. 감사합니다!"
                }
                await tx.finish()
                return isFullGameUnlocked
            case .pending:
                statusMessage = "승인 대기 중입니다. 승인되면 자동 해금됩니다."
                return false
            case .userCancelled:
                statusMessage = ""
                return false
            @unknown default:
                statusMessage = "결제 상태를 확인할 수 없습니다."
                return false
            }
        } catch {
            statusMessage = "결제를 완료하지 못했습니다."
            return false
        }
    }

    func restorePurchases() async {
        isLoading = true
        statusMessage = "구매 내역을 확인하는 중..."
        defer { isLoading = false }
        do {
            try await AppStore.sync()
            await refreshEntitlements()
            statusMessage = isFullGameUnlocked
                ? "구매 내역이 복원되었습니다!"
                : "복원할 본편 구매 내역이 없습니다."
        } catch {
            statusMessage = "구매 복원에 실패했습니다. 연결을 확인해 주세요."
        }
    }

    func refreshEntitlements() async {
        var unlocked = false
        for await result in Transaction.currentEntitlements {
            if case .verified(let tx) = result,
               tx.productID == Self.fullGameProductID,
               tx.revocationDate == nil {
                unlocked = true
                break
            }
        }
        if unlocked {
            setUnlocked(true)
        }
    }

    func debugForceUnlock(_ value: Bool) {
        #if DEBUG
        setUnlocked(value)
        #endif
    }

    private func setUnlocked(_ value: Bool) {
        guard isFullGameUnlocked != value else { return }
        isFullGameUnlocked = value
        onUnlockChanged?(value)
    }

    private func startTransactionListener() {
        updatesTask = Task { [weak self] in
            for await result in Transaction.updates {
                guard let self else { break }
                if case .verified(let tx) = result {
                    if tx.productID == Self.fullGameProductID {
                        await MainActor.run {
                            self.setUnlocked(tx.revocationDate == nil)
                        }
                    }
                    await tx.finish()
                }
            }
        }
    }

    private func checkVerified<T>(_ result: VerificationResult<T>) throws -> T {
        switch result {
        case .verified(let safe): return safe
        case .unverified(_, let error): throw error
        }
    }
}
