import Foundation

// MARK: - Protocol

protocol AuthServiceProtocol {
    func signIn(email: String, password: String) async throws -> AppUser
    func signUp(email: String, password: String, fullName: String) async throws -> AppUser
    func signOut() async throws
    func currentUser() async -> AppUser?
}

// MARK: - Implementation

final class AuthService: AuthServiceProtocol {
    private let config: AppConfig
    private let networkService: NetworkServiceProtocol
    private var cachedUser: AppUser?

    init(config: AppConfig, networkService: NetworkServiceProtocol) {
        self.config = config
        self.networkService = networkService
    }

    func signIn(email: String, password: String) async throws -> AppUser {
        let body = try JSONEncoder().encode(["email": email, "password": password])
        let url = "\(config.supabaseURL)/auth/v1/token?grant_type=password"

        struct AuthResponse: Decodable {
            let user: SupabaseUser
            let accessToken: String

            enum CodingKeys: String, CodingKey {
                case user
                case accessToken = "access_token"
            }
        }

        struct SupabaseUser: Decodable {
            let id: UUID
            let email: String
        }

        let response: AuthResponse = try await networkService.request(
            url: url,
            method: .post,
            headers: [
                "apikey": config.supabaseAnonKey,
            ],
            body: body,
            retryPolicy: .default
        )

        let user = AppUser(
            id: response.user.id,
            email: response.user.email,
            fullName: email.components(separatedBy: "@").first ?? "User",
            role: .contractor,
            createdAt: Date(),
            updatedAt: Date()
        )
        cachedUser = user
        SentryLogger.setUser(id: user.id.uuidString, email: user.email)
        return user
    }

    func signUp(email: String, password: String, fullName: String) async throws -> AppUser {
        let body = try JSONEncoder().encode([
            "email": email,
            "password": password,
            "data": ["full_name": fullName],
        ] as [String: Any])

        let url = "\(config.supabaseURL)/auth/v1/signup"

        struct SignUpResponse: Decodable {
            let id: UUID
            let email: String
        }

        let response: SignUpResponse = try await networkService.request(
            url: url,
            method: .post,
            headers: ["apikey": config.supabaseAnonKey],
            body: body,
            retryPolicy: .default
        )

        let user = AppUser(
            id: response.id,
            email: response.email,
            fullName: fullName,
            role: .contractor,
            createdAt: Date(),
            updatedAt: Date()
        )
        cachedUser = user
        return user
    }

    func signOut() async throws {
        cachedUser = nil
    }

    func currentUser() async -> AppUser? {
        return cachedUser
    }
}
