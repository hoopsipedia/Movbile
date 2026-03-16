import Foundation

// MARK: - Errors

enum NetworkError: LocalizedError {
    case invalidURL
    case invalidResponse
    case httpError(statusCode: Int, data: Data?)
    case decodingError(Error)
    case timeout
    case noConnection
    case unknown

    var errorDescription: String? {
        switch self {
        case .invalidURL: return "Invalid URL"
        case .invalidResponse: return "Invalid response from server"
        case .httpError(let code, _): return "HTTP error: \(code)"
        case .decodingError(let err): return "Decoding error: \(err.localizedDescription)"
        case .timeout: return "Request timed out"
        case .noConnection: return "No internet connection"
        case .unknown: return "Unknown error occurred"
        }
    }
}

// MARK: - Protocol

protocol NetworkServiceProtocol {
    func request<T: Decodable>(
        url: String,
        method: HTTPMethod,
        headers: [String: String],
        body: Data?,
        retryPolicy: RetryPolicy
    ) async throws -> T

    func upload(
        url: String,
        fileData: Data,
        fileName: String,
        mimeType: String,
        headers: [String: String],
        retryPolicy: RetryPolicy
    ) async throws -> Data
}

enum HTTPMethod: String {
    case get = "GET"
    case post = "POST"
    case put = "PUT"
    case patch = "PATCH"
    case delete = "DELETE"
}

// MARK: - Implementation

final class NetworkService: NetworkServiceProtocol {
    private let session: URLSession
    private let config: AppConfig
    private let decoder: JSONDecoder

    init(config: AppConfig, session: URLSession = .shared) {
        self.config = config
        self.session = session
        self.decoder = JSONDecoder()
        self.decoder.dateDecodingStrategy = .iso8601
    }

    func request<T: Decodable>(
        url: String,
        method: HTTPMethod = .get,
        headers: [String: String] = [:],
        body: Data? = nil,
        retryPolicy: RetryPolicy = .default
    ) async throws -> T {
        return try await retryPolicy.execute {
            guard let requestURL = URL(string: url) else {
                throw NetworkError.invalidURL
            }

            var request = URLRequest(url: requestURL)
            request.httpMethod = method.rawValue
            request.httpBody = body
            request.timeoutInterval = 30

            var allHeaders = headers
            allHeaders["Content-Type"] = allHeaders["Content-Type"] ?? "application/json"
            for (key, value) in allHeaders {
                request.setValue(value, forHTTPHeaderField: key)
            }

            let (data, response) = try await self.session.data(for: request)

            guard let httpResponse = response as? HTTPURLResponse else {
                throw NetworkError.invalidResponse
            }

            guard (200...299).contains(httpResponse.statusCode) else {
                throw NetworkError.httpError(statusCode: httpResponse.statusCode, data: data)
            }

            do {
                return try self.decoder.decode(T.self, from: data)
            } catch {
                throw NetworkError.decodingError(error)
            }
        }
    }

    func upload(
        url: String,
        fileData: Data,
        fileName: String,
        mimeType: String,
        headers: [String: String] = [:],
        retryPolicy: RetryPolicy = .default
    ) async throws -> Data {
        return try await retryPolicy.execute {
            guard let requestURL = URL(string: url) else {
                throw NetworkError.invalidURL
            }

            let boundary = UUID().uuidString
            var request = URLRequest(url: requestURL)
            request.httpMethod = "POST"
            request.timeoutInterval = 120

            for (key, value) in headers {
                request.setValue(value, forHTTPHeaderField: key)
            }
            request.setValue(
                "multipart/form-data; boundary=\(boundary)",
                forHTTPHeaderField: "Content-Type"
            )

            var bodyData = Data()
            bodyData.append("--\(boundary)\r\n".data(using: .utf8)!)
            bodyData.append(
                "Content-Disposition: form-data; name=\"file\"; filename=\"\(fileName)\"\r\n"
                    .data(using: .utf8)!
            )
            bodyData.append("Content-Type: \(mimeType)\r\n\r\n".data(using: .utf8)!)
            bodyData.append(fileData)
            bodyData.append("\r\n--\(boundary)--\r\n".data(using: .utf8)!)
            request.httpBody = bodyData

            let (data, response) = try await self.session.data(for: request)

            guard let httpResponse = response as? HTTPURLResponse else {
                throw NetworkError.invalidResponse
            }

            guard (200...299).contains(httpResponse.statusCode) else {
                throw NetworkError.httpError(statusCode: httpResponse.statusCode, data: data)
            }

            return data
        }
    }
}
