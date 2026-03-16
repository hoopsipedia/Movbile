import Foundation
import Combine

@MainActor
final class ProjectViewModel: ObservableObject {
    @Published var projects: [Project] = []
    @Published var selectedProject: Project?
    @Published var isLoading = false
    @Published var errorMessage: String?

    private let networkService: NetworkServiceProtocol
    private let storageService: StorageServiceProtocol

    init(networkService: NetworkServiceProtocol, storageService: StorageServiceProtocol) {
        self.networkService = networkService
        self.storageService = storageService
    }

    func loadProjects(for userID: UUID, supabaseURL: String, apiKey: String) async {
        isLoading = true
        errorMessage = nil
        do {
            let url = "\(supabaseURL)/rest/v1/projects?contractor_id=eq.\(userID)"
            let fetched: [Project] = try await networkService.request(
                url: url,
                method: .get,
                headers: [
                    "apikey": apiKey,
                    "Authorization": "Bearer \(apiKey)",
                ],
                body: nil,
                retryPolicy: .default
            )
            projects = fetched
        } catch {
            errorMessage = error.localizedDescription
            SentryLogger.capture(error: error, context: ["action": "load_projects"])
        }
        isLoading = false
    }

    func uploadBaseQuote(pdfData: Data, for project: Project) async {
        isLoading = true
        errorMessage = nil
        do {
            let pdfURL = try await storageService.uploadPDF(data: pdfData, projectID: project.id)
            let extractedText = try storageService.extractTextFromPDF(data: pdfData)

            // Update project with PDF URL and extracted text
            if let index = projects.firstIndex(where: { $0.id == project.id }) {
                projects[index].baseQuotePDFURL = pdfURL
                projects[index].baseQuoteText = extractedText
            }

            SentryLogger.breadcrumb("PDF uploaded for project \(project.id)", category: "storage")
        } catch {
            errorMessage = error.localizedDescription
            SentryLogger.capture(error: error, context: ["action": "upload_pdf"])
        }
        isLoading = false
    }
}
