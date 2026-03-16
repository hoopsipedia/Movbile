import Foundation

struct AppUser: Codable, Identifiable, Equatable {
    let id: UUID
    var email: String
    var fullName: String
    var companyName: String?
    var phone: String?
    var role: UserRole
    var avatarURL: String?
    let createdAt: Date
    var updatedAt: Date

    enum UserRole: String, Codable, CaseIterable {
        case contractor
        case homeowner
        case admin
    }

    enum CodingKeys: String, CodingKey {
        case id, email, phone, role
        case fullName = "full_name"
        case companyName = "company_name"
        case avatarURL = "avatar_url"
        case createdAt = "created_at"
        case updatedAt = "updated_at"
    }
}
