import Foundation

struct SavingsSummary: Codable {
    let totalSaved: Double
    let wishesTracked: Int
    let dealsFound: Int
    let bestDiscountPct: Double

    enum CodingKeys: String, CodingKey {
        case totalSaved = "total_saved"
        case wishesTracked = "wishes_tracked"
        case dealsFound = "deals_found"
        case bestDiscountPct = "best_discount_pct"
    }
}
