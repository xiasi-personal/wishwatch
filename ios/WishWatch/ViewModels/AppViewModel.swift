import Foundation
import Observation
import SwiftUI

@MainActor
@Observable
final class AppViewModel {
    // Data
    var wishes: [Wish] = []
    var deals: [Deal] = []
    var savings: SavingsSummary = SavingsSummary(
        totalSaved: 0, wishesTracked: 0, dealsFound: 0, bestDiscountPct: 0
    )

    // UI state
    var isLoading = false
    var showAddWish = false
    var errorMessage: String?

    private let api = APIService.shared

    // MARK: - Load everything

    func loadAll() async {
        isLoading = true
        errorMessage = nil
        do {
            async let w = api.fetchWishes()
            async let d = api.fetchDeals()
            async let s = api.fetchSavings()
            wishes = try await w
            deals = try await d
            savings = try await s
        } catch {
            errorMessage = "Could not connect to WishWatch server."
        }
        isLoading = false
    }

    // MARK: - Wishes

    func addWish(
        title: String,
        description: String?,
        category: WishCategory,
        maxPrice: Double?,
        neededBy: String?
    ) async {
        let payload = WishCreatePayload(
            title: title,
            description: description,
            category: category,
            maxPrice: maxPrice,
            neededBy: neededBy
        )
        do {
            let wish = try await api.createWish(payload)
            withAnimation(.spring(response: 0.4)) {
                wishes.insert(wish, at: 0)
            }
            // Refresh deals & savings after adding
            deals = try await api.fetchDeals()
            savings = try await api.fetchSavings()
        } catch {
            errorMessage = "Failed to save wish."
        }
    }

    func deleteWish(_ id: String) async {
        do {
            try await api.deleteWish(id)
            withAnimation(.spring(response: 0.3)) {
                wishes.removeAll { $0.id == id }
                deals.removeAll { $0.wishId == id }
            }
            savings = try await api.fetchSavings()
        } catch {
            errorMessage = "Could not delete wish."
        }
    }

    func markPurchased(_ wishId: String) async {
        do {
            try await api.markPurchased(wishId)
            await loadAll()
        } catch {
            errorMessage = "Could not mark as purchased."
        }
    }

    // MARK: - Deals

    func refreshDeals() async {
        do {
            try await api.refreshDeals()
            deals = try await api.fetchDeals()
            wishes = try await api.fetchWishes()
            savings = try await api.fetchSavings()
        } catch {
            errorMessage = "Deal refresh failed."
        }
    }

    // MARK: - Helpers

    func dealsForWish(_ wishId: String) -> [Deal] {
        deals.filter { $0.wishId == wishId }
            .sorted { $0.similarityScore > $1.similarityScore }
    }

    var activeWishes: [Wish] {
        wishes.filter { $0.status != .purchased }
    }

    var topDeals: [Deal] {
        Array(
            deals.sorted { $0.discountPct > $1.discountPct }
                .prefix(10)
        )
    }
}
