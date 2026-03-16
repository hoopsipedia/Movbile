import Foundation

// MARK: - Protocol

protocol StorageServiceProtocol {
    func uploadPDF(data: Data, projectID: UUID) async throws -> String
    func extractTextFromPDF(data: Data) throws -> String
    func uploadAudio(data: Data, transcriptID: UUID) async throws -> String
}

// MARK: - Implementation

final class StorageService: StorageServiceProtocol {
    private let config: AppConfig
    private let networkService: NetworkServiceProtocol

    init(config: AppConfig, networkService: NetworkServiceProtocol) {
        self.config = config
        self.networkService = networkService
    }

    func uploadPDF(data: Data, projectID: UUID) async throws -> String {
        let fileName = "\(projectID.uuidString)/quote.pdf"
        let url = "\(config.supabaseURL)/storage/v1/object/quotes/\(fileName)"

        _ = try await networkService.upload(
            url: url,
            fileData: data,
            fileName: "quote.pdf",
            mimeType: "application/pdf",
            headers: [
                "apikey": config.supabaseAnonKey,
                "Authorization": "Bearer \(config.supabaseAnonKey)",
            ],
            retryPolicy: .default
        )

        return "\(config.supabaseURL)/storage/v1/object/public/quotes/\(fileName)"
    }

    func extractTextFromPDF(data: Data) throws -> String {
        // Basic PDF text extraction using PDFKit would be used on iOS
        // For the MVP, we use a simple approach
        guard data.count > 4,
              let header = String(data: data.prefix(5), encoding: .ascii),
              header.hasPrefix("%PDF") else {
            throw AuditorError.invalidPDF
        }

        // In production, use PDFKit:
        // let pdfDocument = PDFDocument(data: data)
        // return pdfDocument?.string ?? ""

        // For now, return a placeholder that indicates real extraction needed
        if let text = String(data: data, encoding: .utf8) {
            // Filter out binary content, keep readable text
            let readable = text.unicodeScalars
                .filter { CharacterSet.alphanumerics.contains($0) || CharacterSet.whitespaces.contains($0) || CharacterSet.punctuationCharacters.contains($0) }
                .map { String($0) }
                .joined()
            return readable
        }
        throw AuditorError.invalidPDF
    }

    func uploadAudio(data: Data, transcriptID: UUID) async throws -> String {
        let fileName = "\(transcriptID.uuidString).m4a"
        let url = "\(config.supabaseURL)/storage/v1/object/audio/\(fileName)"

        _ = try await networkService.upload(
            url: url,
            fileData: data,
            fileName: fileName,
            mimeType: "audio/m4a",
            headers: [
                "apikey": config.supabaseAnonKey,
                "Authorization": "Bearer \(config.supabaseAnonKey)",
            ],
            retryPolicy: .default
        )

        return "\(config.supabaseURL)/storage/v1/object/public/audio/\(fileName)"
    }
}
