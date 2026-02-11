import Foundation

enum WishStatus: String, Codable, CaseIterable {
    case active = "active"
    case dealFound = "deal_found"
    case purchased = "purchased"
    case expired = "expired"

    var label: String {
        switch self {
        case .active: return "Tracking"
        case .dealFound: return "Deal Found!"
        case .purchased: return "Purchased"
        case .expired: return "Expired"
        }
    }
}

enum WishCategory: String, Codable, CaseIterable, Identifiable {
    case electronics, home, fashion, sports, beauty, toys, books, automotive, grocery, other

    var id: String { rawValue }

    var emoji: String {
        switch self {
        case .electronics: return "📱"
        case .home:        return "🏠"
        case .fashion:     return "👗"
        case .sports:      return "⚽"
        case .beauty:      return "💄"
        case .toys:        return "🧸"
        case .books:       return "📚"
        case .automotive:  return "🚗"
        case .grocery:     return "🛒"
        case .other:       return "📦"
        }
    }

    var displayName: String { rawValue.capitalized }
}

struct Wish: Codable, Identifiable {
    let id: String
    var title: String
    var description: String?
    var category: WishCategory
    var maxPrice: Double?
    var neededBy: String?
    var status: WishStatus
    let createdAt: Date
    var dealCount: Int

    enum CodingKeys: String, CodingKey {
        case id, title, description, category, status
        case maxPrice = "max_price"
        case neededBy = "needed_by"
        case createdAt = "created_at"
        case dealCount = "deal_count"
    }
}

struct WishCreatePayload: Codable {
    let title: String
    let description: String?
    let category: WishCategory
    let maxPrice: Double?
    let neededBy: String?

    enum CodingKeys: String, CodingKey {
        case title, description, category
        case maxPrice = "max_price"
        case neededBy = "needed_by"
    }
}
