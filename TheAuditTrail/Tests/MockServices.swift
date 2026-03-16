import Foundation
@testable import TheAuditTrail

// MARK: - Mock Network Service

final class MockNetworkService: NetworkServiceProtocol {
    var shouldFail = false
    var failureError: Error = NetworkError.unknown
    var responseData: Any?
    var requestCount = 0
    var lastURL: String?
    var simulateTimeout = false
    var delaySeconds: TimeInterval = 0

    func request<T: Decodable>(
        url: String,
        method: HTTPMethod,
        headers: [String: String],
        body: Data?,
        retryPolicy: RetryPolicy
    ) async throws -> T {
        requestCount += 1
        lastURL = url

        if delaySeconds > 0 {
            try await Task.sleep(nanoseconds: UInt64(delaySeconds * 1_000_000_000))
        }

        if simulateTimeout {
            throw NetworkError.timeout
        }

        if shouldFail {
            throw failureError
        }

        guard let data = responseData as? T else {
            throw NetworkError.decodingError(
                NSError(domain: "Mock", code: 0, userInfo: [NSLocalizedDescriptionKey: "No mock data"])
            )
        }
        return data
    }

    func upload(
        url: String,
        fileData: Data,
        fileName: String,
        mimeType: String,
        headers: [String: String],
        retryPolicy: RetryPolicy
    ) async throws -> Data {
        requestCount += 1
        lastURL = url

        if simulateTimeout {
            throw NetworkError.timeout
        }

        if shouldFail {
            throw failureError
        }

        if let data = responseData as? Data {
            return data
        }

        return Data()
    }
}

// MARK: - Mock Audio Service

final class MockAudioService: AudioServiceProtocol {
    var isRecording: Bool = false
    var currentDuration: TimeInterval = 0
    var shouldFailStart = false
    var simulateInterruption = false
    private var recordingURL: URL?

    func startRecording() throws -> URL {
        if shouldFailStart {
            throw AudioError.microphonePermissionDenied
        }
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("test_recording.m4a")
        // Create a minimal file for testing
        try Data(count: 100).write(to: url)
        recordingURL = url
        isRecording = true
        return url
    }

    func stopRecording() -> (url: URL, duration: TimeInterval)? {
        isRecording = false
        guard let url = recordingURL else { return nil }
        return (url, currentDuration)
    }

    func getAudioData(from url: URL) throws -> Data {
        if simulateInterruption {
            throw AudioError.interruptedRecording
        }
        guard FileManager.default.fileExists(atPath: url.path) else {
            throw AudioError.fileNotFound
        }
        return try Data(contentsOf: url)
    }
}

// MARK: - Mock Transcription Service

final class MockTranscriptionService: TranscriptionServiceProtocol {
    var shouldFail = false
    var mockTranscript = "We need to add a new bathroom on the second floor and replace all the copper piping with PEX."
    var simulateTimeout = false

    func transcribe(audioData: Data, fileName: String) async throws -> String {
        if simulateTimeout {
            throw NetworkError.timeout
        }
        if shouldFail {
            throw TranscriptionError.emptyTranscript
        }
        return mockTranscript
    }
}

// MARK: - Mock Auditor Service

final class MockAuditorService: AuditorServiceProtocol {
    var shouldFail = false
    var simulateTimeout = false
    var mockComparison = AuditComparison(
        originalScope: [
            "Kitchen remodel",
            "Replace countertops",
            "Install new backsplash",
        ],
        spokenItems: [
            "Kitchen remodel",
            "Replace countertops",
            "Install new backsplash",
            "Add second floor bathroom",
            "Replace copper with PEX",
        ],
        newItems: [
            IdentifiedNewTask(
                description: "Add second floor bathroom",
                reasoning: "Not mentioned in original quote - new construction work",
                suggestedCost: 15000
            ),
            IdentifiedNewTask(
                description: "Replace copper piping with PEX",
                reasoning: "Plumbing material change not in original scope",
                suggestedCost: 8000
            ),
        ],
        matchedItems: [
            "Kitchen remodel",
            "Replace countertops",
            "Install new backsplash",
        ],
        confidence: 0.92
    )

    func compareTranscriptToQuote(transcript: String, baseQuoteText: String) async throws -> AuditComparison {
        if simulateTimeout {
            throw NetworkError.timeout
        }
        if shouldFail {
            throw AuditorError.comparisonFailed("Mock failure")
        }
        return mockComparison
    }

    func generateChangeOrder(
        comparison: AuditComparison,
        projectTitle: String
    ) async throws -> (title: String, summary: String, tasks: [NewTask]) {
        if shouldFail {
            throw AuditorError.emptyResponse
        }
        let tasks = comparison.newItems.map {
            NewTask(description: $0.description, estimatedCost: $0.suggestedCost ?? 0)
        }
        return (
            "Change Order - \(projectTitle)",
            "Additional work identified during site visit.",
            tasks
        )
    }
}

// MARK: - Mock Auth Service

final class MockAuthService: AuthServiceProtocol {
    var shouldFail = false
    var mockUser = AppUser(
        id: UUID(),
        email: "test@contractor.com",
        fullName: "Test Contractor",
        companyName: "Test Co",
        role: .contractor,
        createdAt: Date(),
        updatedAt: Date()
    )

    func signIn(email: String, password: String) async throws -> AppUser {
        if shouldFail { throw NetworkError.httpError(statusCode: 401, data: nil) }
        return mockUser
    }

    func signUp(email: String, password: String, fullName: String) async throws -> AppUser {
        if shouldFail { throw NetworkError.httpError(statusCode: 400, data: nil) }
        return mockUser
    }

    func signOut() async throws {}
    func currentUser() async -> AppUser? { shouldFail ? nil : mockUser }
}

// MARK: - Mock Offline Cache Service

final class MockOfflineCacheService: OfflineCacheServiceProtocol {
    var cachedTranscripts: [CachedTranscript] = []
    var cachedChangeOrders: [CachedChangeOrder] = []

    func cacheTranscript(projectID: UUID, recordedBy: UUID, audioFilePath: String, transcriptText: String, durationSeconds: Int, in context: any SwiftData.ModelContext) throws {}
    func getUnsyncedTranscripts(in context: any SwiftData.ModelContext) throws -> [CachedTranscript] { return [] }
    func markTranscriptSynced(_ localID: UUID, in context: any SwiftData.ModelContext) throws {}
    func cacheChangeOrder(projectID: UUID, title: String, summary: String, tasks: [NewTask], totalAmount: Double, in context: any SwiftData.ModelContext) throws {}
    func getUnsyncedChangeOrders(in context: any SwiftData.ModelContext) throws -> [CachedChangeOrder] { return [] }
    func markChangeOrderSynced(_ localID: UUID, in context: any SwiftData.ModelContext) throws {}
}

// MARK: - Mock Storage Service

final class MockStorageService: StorageServiceProtocol {
    var shouldFail = false

    func uploadPDF(data: Data, projectID: UUID) async throws -> String {
        if shouldFail { throw NetworkError.unknown }
        return "https://example.com/quote.pdf"
    }

    func extractTextFromPDF(data: Data) throws -> String {
        guard data.count > 4 else { throw AuditorError.invalidPDF }
        let header = String(data: data.prefix(5), encoding: .ascii) ?? ""
        if !header.hasPrefix("%PDF") {
            throw AuditorError.invalidPDF
        }
        return "Kitchen remodel\nReplace countertops\nInstall new backsplash"
    }

    func uploadAudio(data: Data, transcriptID: UUID) async throws -> String {
        if shouldFail { throw NetworkError.unknown }
        return "https://example.com/audio.m4a"
    }
}
