import Foundation
import Combine

/// Module C ViewModel: The Closer - Generates change orders and signature links.
@MainActor
final class CloserViewModel: ObservableObject {
    @Published var changeOrder: ChangeOrder?
    @Published var isGenerating = false
    @Published var errorMessage: String?
    @Published var signatureLink: String?

    private let networkService: NetworkServiceProtocol
    private let auditorService: AuditorServiceProtocol

    init(networkService: NetworkServiceProtocol, auditorService: AuditorServiceProtocol) {
        self.networkService = networkService
        self.auditorService = auditorService
    }

    func generateChangeOrder(
        from comparison: AuditComparison,
        projectID: UUID,
        projectTitle: String,
        createdBy: UUID
    ) async {
        isGenerating = true
        errorMessage = nil

        do {
            let (title, summary, tasks) = try await auditorService.generateChangeOrder(
                comparison: comparison,
                projectTitle: projectTitle
            )

            let totalAmount = tasks.reduce(Decimal.zero) { $0 + $1.estimatedCost }

            let order = ChangeOrder(
                id: UUID(),
                projectID: projectID,
                transcriptID: nil,
                createdBy: createdBy,
                title: title,
                summary: summary,
                newTasks: tasks,
                totalAdditionalAmount: totalAmount,
                status: .draft,
                createdAt: Date(),
                updatedAt: Date()
            )

            changeOrder = order
            signatureLink = generateSignatureLink(for: order.id)

            SentryLogger.breadcrumb(
                "Change order generated: \(tasks.count) tasks, $\(totalAmount)",
                category: "closer"
            )
        } catch {
            errorMessage = error.localizedDescription
            SentryLogger.capture(error: error, context: ["action": "generate_change_order"])
        }

        isGenerating = false
    }

    func sendForSignature() async {
        guard var order = changeOrder else {
            errorMessage = "No change order to send"
            return
        }

        order.status = .pendingSignature
        order.signatureURL = signatureLink
        changeOrder = order

        SentryLogger.breadcrumb("Change order sent for signature", category: "closer")
    }

    private func generateSignatureLink(for changeOrderID: UUID) -> String {
        // In production, this would create a secure, time-limited signing URL
        return "https://app.theaudittrail.com/sign/\(changeOrderID.uuidString)"
    }

    func reset() {
        changeOrder = nil
        signatureLink = nil
        errorMessage = nil
    }
}
