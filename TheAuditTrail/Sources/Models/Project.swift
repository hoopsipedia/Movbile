import Foundation

struct Project: Codable, Identifiable, Equatable {
    let id: UUID
    let contractorID: UUID
    var homeownerID: UUID?
    var title: String
    var address: String?
    var description: String?
    var status: ProjectStatus
    var baseQuotePDFURL: String?
    var baseQuoteText: String?
    var totalOriginalAmount: Decimal?
    let createdAt: Date
    var updatedAt: Date

    enum ProjectStatus: String, Codable, CaseIterable {
        case active
        case completed
        case archived
    }

    enum CodingKeys: String, CodingKey {
        case id, title, address, description, status
        case contractorID = "contractor_id"
        case homeownerID = "homeowner_id"
        case baseQuotePDFURL = "base_quote_pdf_url"
        case baseQuoteText = "base_quote_text"
        case totalOriginalAmount = "total_original_amount"
        case createdAt = "created_at"
        case updatedAt = "updated_at"
    }
}
