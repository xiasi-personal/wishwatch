import Foundation

/// Lightweight async networking layer for the WishWatch backend.
final class APIService {
    static let shared = APIService()

    // Change this to your Mac's LAN IP when testing on a real device.
    private let baseURL = "http://localhost:4000"

    private let decoder: JSONDecoder = {
        let d = JSONDecoder()
        d.dateDecodingStrategy = .custom { decoder in
            let container = try decoder.singleValueContainer()
            let str = try container.decode(String.self)
            // Try ISO-8601 with fractional seconds first
            let iso = ISO8601DateFormatter()
            iso.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
            if let date = iso.date(from: str) { return date }
            iso.formatOptions = [.withInternetDateTime]
            if let date = iso.date(from: str) { return date }
            // Fallback
            let df = DateFormatter()
            df.dateFormat = "yyyy-MM-dd'T'HH:mm:ss.SSSSSS"
            if let date = df.date(from: str) { return date }
            df.dateFormat = "yyyy-MM-dd'T'HH:mm:ss"
            if let date = df.date(from: str) { return date }
            throw DecodingError.dataCorruptedError(
                in: container,
                debugDescription: "Cannot decode date: \(str)"
            )
        }
        return d
    }()

    private let encoder: JSONEncoder = {
        let e = JSONEncoder()
        e.keyEncodingStrategy = .convertToSnakeCase
        return e
    }()

    // MARK: - Generic request

    private func request<T: Decodable>(
        _ method: String,
        path: String,
        body: (any Encodable)? = nil
    ) async throws -> T {
        guard let url = URL(string: "\(baseURL)\(path)") else {
            throw URLError(.badURL)
        }
        var req = URLRequest(url: url)
        req.httpMethod = method
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        if let body {
            req.httpBody = try encoder.encode(body)
        }
        let (data, response) = try await URLSession.shared.data(for: req)
        guard let http = response as? HTTPURLResponse, 200..<300 ~= http.statusCode else {
            throw URLError(.badServerResponse)
        }
        return try decoder.decode(T.self, from: data)
    }

    // MARK: - Wishes

    func fetchWishes() async throws -> [Wish] {
        try await request("GET", path: "/wishes")
    }

    func createWish(_ payload: WishCreatePayload) async throws -> Wish {
        try await request("POST", path: "/wishes", body: payload)
    }

    func deleteWish(_ id: String) async throws {
        let _: [String: Bool] = try await request("DELETE", path: "/wishes/\(id)")
    }

    func markPurchased(_ wishId: String) async throws {
        let _: [String: Bool] = try await request(
            "POST", path: "/wishes/\(wishId)/purchased"
        )
    }

    // MARK: - Deals

    func fetchDeals() async throws -> [Deal] {
        try await request("GET", path: "/deals")
    }

    func fetchDealsForWish(_ wishId: String) async throws -> [Deal] {
        try await request("GET", path: "/deals/\(wishId)")
    }

    func refreshDeals() async throws {
        let _: [String: AnyCodable] = try await request("POST", path: "/deals/refresh")
    }

    // MARK: - Savings

    func fetchSavings() async throws -> SavingsSummary {
        try await request("GET", path: "/savings")
    }
}

// Helper to decode heterogeneous JSON values
struct AnyCodable: Codable {
    let value: Any
    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if let b = try? container.decode(Bool.self) { value = b }
        else if let i = try? container.decode(Int.self) { value = i }
        else if let d = try? container.decode(Double.self) { value = d }
        else if let s = try? container.decode(String.self) { value = s }
        else { value = "" }
    }
    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        if let b = value as? Bool { try container.encode(b) }
        else if let i = value as? Int { try container.encode(i) }
        else if let d = value as? Double { try container.encode(d) }
        else if let s = value as? String { try container.encode(s) }
    }
}
