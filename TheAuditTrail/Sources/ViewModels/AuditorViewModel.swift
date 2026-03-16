import Foundation
import Combine

/// Module B ViewModel: The Auditor - Compares transcript to base quote.
@MainActor
final class AuditorViewModel: ObservableObject {
    @Published var comparison: AuditComparison?
    @Published var isComparing = false
    @Published var errorMessage: String?
    @Published var newItemCount: Int = 0

    private let auditorService: AuditorServiceProtocol

    init(auditorService: AuditorServiceProtocol) {
        self.auditorService = auditorService
    }

    func runComparison(transcript: String, baseQuoteText: String) async {
        guard !transcript.isEmpty, !baseQuoteText.isEmpty else {
            errorMessage = "Both transcript and base quote are required"
            return
        }

        isComparing = true
        errorMessage = nil

        do {
            let result = try await auditorService.compareTranscriptToQuote(
                transcript: transcript,
                baseQuoteText: baseQuoteText
            )
            comparison = result
            newItemCount = result.newItems.count
            SentryLogger.breadcrumb(
                "Comparison complete: \(result.newItems.count) new items",
                category: "auditor"
            )
        } catch {
            errorMessage = error.localizedDescription
            SentryLogger.capture(error: error, context: ["action": "run_comparison"])
        }

        isComparing = false
    }

    func reset() {
        comparison = nil
        newItemCount = 0
        errorMessage = nil
    }
}
