import Foundation

struct Deal: Codable, Identifiable {
    let id: String
    let wishId: String
    let title: String
    let originalPrice: Double
    let salePrice: Double
    let discountPct: Double
    let retailer: String
    let url: String
    let imageUrl: String?
    let similarityScore: Double
    let matchedAt: Date

    enum CodingKeys: String, CodingKey {
        case id, title, retailer, url
        case wishId = "wish_id"
        case originalPrice = "original_price"
        case salePrice = "sale_price"
        case discountPct = "discount_pct"
        case imageUrl = "image_url"
        case similarityScore = "similarity_score"
        case matchedAt = "matched_at"
    }

    var savings: Double { originalPrice - salePrice }
}
