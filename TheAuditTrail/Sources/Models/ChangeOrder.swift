import Foundation

struct ChangeOrder: Codable, Identifiable, Equatable {
    let id: UUID
    let projectID: UUID
    var transcriptID: UUID?
    let createdBy: UUID
    var title: String
    var summary: String
    var newTasks: [NewTask]
    var totalAdditionalAmount: Decimal
    var status: ChangeOrderStatus
    var signatureURL: String?
    var signedAt: Date?
    var signedBy: UUID?
    var pdfURL: String?
    let createdAt: Date
    var updatedAt: Date

    enum ChangeOrderStatus: String, Codable, CaseIterable {
        case draft
        case pendingSignature = "pending_signature"
        case signed
        case rejected
    }

    enum CodingKeys: String, CodingKey {
        case id, title, summary, status
        case projectID = "project_id"
        case transcriptID = "transcript_id"
        case createdBy = "created_by"
        case newTasks = "new_tasks"
        case totalAdditionalAmount = "total_additional_amount"
        case signatureURL = "signature_url"
        case signedAt = "signed_at"
        case signedBy = "signed_by"
        case pdfURL = "pdf_url"
        case createdAt = "created_at"
        case updatedAt = "updated_at"
    }
}

struct NewTask: Codable, Identifiable, Equatable {
    var id: UUID = UUID()
    var description: String
    var estimatedCost: Decimal

    enum CodingKeys: String, CodingKey {
        case id, description
        case estimatedCost = "estimated_cost"
    }
}
