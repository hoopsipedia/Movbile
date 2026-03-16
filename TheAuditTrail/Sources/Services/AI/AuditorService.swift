import Foundation

// MARK: - Protocol

protocol AuditorServiceProtocol {
    func compareTranscriptToQuote(
        transcript: String,
        baseQuoteText: String
    ) async throws -> AuditComparison

    func generateChangeOrder(
        comparison: AuditComparison,
        projectTitle: String
    ) async throws -> (title: String, summary: String, tasks: [NewTask])
}

// MARK: - Implementation (Anthropic Claude)

final class AuditorService: AuditorServiceProtocol {
    private let config: AppConfig
    private let networkService: NetworkServiceProtocol

    init(config: AppConfig, networkService: NetworkServiceProtocol) {
        self.config = config
        self.networkService = networkService
    }

    /// Module B: The Auditor - Compare transcript against base quote using Claude.
    func compareTranscriptToQuote(
        transcript: String,
        baseQuoteText: String
    ) async throws -> AuditComparison {
        let systemPrompt = """
        You are a construction contract auditor. Compare the contractor's spoken notes \
        against the original project quote. Identify any NEW tasks or work items mentioned \
        in the spoken notes that are NOT covered in the original quote. These represent \
        potential scope creep that needs a change order.

        Respond in JSON format with this structure:
        {
          "original_scope": ["list of tasks from the original quote"],
          "spoken_items": ["list of tasks mentioned in the transcript"],
          "new_items": [
            {
              "description": "description of new work",
              "reasoning": "why this is outside original scope",
              "suggested_cost": null
            }
          ],
          "matched_items": ["tasks that match between quote and transcript"],
          "confidence": 0.95
        }
        """

        let userPrompt = """
        ORIGINAL QUOTE:
        \(baseQuoteText)

        CONTRACTOR'S SPOKEN NOTES:
        \(transcript)

        Identify all NEW tasks not in the original quote.
        """

        let response = try await callClaude(system: systemPrompt, user: userPrompt)

        guard let jsonData = response.data(using: .utf8) else {
            throw AuditorError.invalidResponse
        }

        let decoder = JSONDecoder()
        let comparison = try decoder.decode(AuditComparison.self, from: jsonData)
        SentryLogger.breadcrumb(
            "Audit comparison complete: \(comparison.newItems.count) new items found",
            category: "ai"
        )
        return comparison
    }

    /// Module C helper: Generate change order content from comparison results.
    func generateChangeOrder(
        comparison: AuditComparison,
        projectTitle: String
    ) async throws -> (title: String, summary: String, tasks: [NewTask]) {
        let itemsDescription = comparison.newItems
            .map { "- \($0.description): \($0.reasoning)" }
            .joined(separator: "\n")

        let prompt = """
        Based on the following new work items identified for project "\(projectTitle)", \
        generate a professional change order. Provide:
        1. A concise title for the change order
        2. A professional summary paragraph
        3. Each task with a reasonable cost estimate in USD

        New items found:
        \(itemsDescription)

        Respond in JSON:
        {
          "title": "Change Order Title",
          "summary": "Professional summary...",
          "tasks": [
            {"description": "task description", "estimated_cost": 500.00}
          ]
        }
        """

        let response = try await callClaude(
            system: "You are a construction project manager creating professional change orders.",
            user: prompt
        )

        guard let jsonData = response.data(using: .utf8) else {
            throw AuditorError.invalidResponse
        }

        struct ChangeOrderResponse: Decodable {
            let title: String
            let summary: String
            let tasks: [TaskItem]

            struct TaskItem: Decodable {
                let description: String
                let estimatedCost: Decimal

                enum CodingKeys: String, CodingKey {
                    case description
                    case estimatedCost = "estimated_cost"
                }
            }
        }

        let decoder = JSONDecoder()
        let result = try decoder.decode(ChangeOrderResponse.self, from: jsonData)

        let tasks = result.tasks.map {
            NewTask(description: $0.description, estimatedCost: $0.estimatedCost)
        }

        return (result.title, result.summary, tasks)
    }

    // MARK: - Private

    private func callClaude(system: String, user: String) async throws -> String {
        let url = "https://api.anthropic.com/v1/messages"

        struct ClaudeRequest: Encodable {
            let model: String
            let maxTokens: Int
            let system: String
            let messages: [Message]

            enum CodingKeys: String, CodingKey {
                case model
                case maxTokens = "max_tokens"
                case system, messages
            }

            struct Message: Encodable {
                let role: String
                let content: String
            }
        }

        struct ClaudeResponse: Decodable {
            let content: [ContentBlock]

            struct ContentBlock: Decodable {
                let text: String
            }
        }

        let requestBody = ClaudeRequest(
            model: "claude-sonnet-4-20250514",
            maxTokens: 4096,
            system: system,
            messages: [
                ClaudeRequest.Message(role: "user", content: user)
            ]
        )

        let body = try JSONEncoder().encode(requestBody)

        let response: ClaudeResponse = try await networkService.request(
            url: url,
            method: .post,
            headers: [
                "x-api-key": config.anthropicAPIKey,
                "anthropic-version": "2023-06-01",
                "Content-Type": "application/json",
            ],
            body: body,
            retryPolicy: .default
        )

        guard let text = response.content.first?.text else {
            throw AuditorError.emptyResponse
        }

        // Extract JSON from markdown code blocks if present
        let cleaned = extractJSON(from: text)
        return cleaned
    }

    private func extractJSON(from text: String) -> String {
        if let jsonStart = text.range(of: "```json"),
           let jsonEnd = text.range(of: "```", range: jsonStart.upperBound..<text.endIndex) {
            return String(text[jsonStart.upperBound..<jsonEnd.lowerBound]).trimmingCharacters(in: .whitespacesAndNewlines)
        }
        if let jsonStart = text.range(of: "```"),
           let jsonEnd = text.range(of: "```", range: jsonStart.upperBound..<text.endIndex) {
            return String(text[jsonStart.upperBound..<jsonEnd.lowerBound]).trimmingCharacters(in: .whitespacesAndNewlines)
        }
        return text.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}

enum AuditorError: LocalizedError {
    case invalidResponse
    case emptyResponse
    case comparisonFailed(String)
    case invalidPDF

    var errorDescription: String? {
        switch self {
        case .invalidResponse: return "Invalid response from AI service"
        case .emptyResponse: return "Empty response from AI service"
        case .comparisonFailed(let reason): return "Comparison failed: \(reason)"
        case .invalidPDF: return "Could not read the PDF file"
        }
    }
}
