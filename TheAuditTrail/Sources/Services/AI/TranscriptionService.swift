import Foundation

// MARK: - Protocol

protocol TranscriptionServiceProtocol {
    func transcribe(audioData: Data, fileName: String) async throws -> String
}

// MARK: - Implementation (OpenAI Whisper)

final class TranscriptionService: TranscriptionServiceProtocol {
    private let config: AppConfig
    private let networkService: NetworkServiceProtocol

    init(config: AppConfig, networkService: NetworkServiceProtocol) {
        self.config = config
        self.networkService = networkService
    }

    func transcribe(audioData: Data, fileName: String) async throws -> String {
        let url = "https://api.openai.com/v1/audio/transcriptions"

        let responseData = try await networkService.upload(
            url: url,
            fileData: audioData,
            fileName: fileName,
            mimeType: "audio/m4a",
            headers: [
                "Authorization": "Bearer \(config.openAIAPIKey)",
            ],
            retryPolicy: .default
        )

        struct WhisperResponse: Decodable {
            let text: String
        }

        let decoder = JSONDecoder()
        let response = try decoder.decode(WhisperResponse.self, from: responseData)

        guard !response.text.isEmpty else {
            throw TranscriptionError.emptyTranscript
        }

        SentryLogger.breadcrumb("Transcription completed: \(response.text.count) chars", category: "ai")
        return response.text
    }
}

enum TranscriptionError: LocalizedError {
    case emptyTranscript
    case audioTooShort
    case unsupportedFormat

    var errorDescription: String? {
        switch self {
        case .emptyTranscript: return "Transcription returned empty text"
        case .audioTooShort: return "Audio recording is too short"
        case .unsupportedFormat: return "Unsupported audio format"
        }
    }
}
