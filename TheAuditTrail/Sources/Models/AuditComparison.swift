import Foundation

/// Result of comparing a voice transcript against a base quote.
struct AuditComparison: Codable, Equatable {
    let originalScope: [String]
    let spokenItems: [String]
    let newItems: [IdentifiedNewTask]
    let matchedItems: [String]
    let confidence: Double

    enum CodingKeys: String, CodingKey {
        case originalScope = "original_scope"
        case spokenItems = "spoken_items"
        case newItems = "new_items"
        case matchedItems = "matched_items"
        case confidence
    }
}

struct IdentifiedNewTask: Codable, Equatable {
    let description: String
    let reasoning: String
    let suggestedCost: Decimal?

    enum CodingKeys: String, CodingKey {
        case description, reasoning
        case suggestedCost = "suggested_cost"
    }
}
