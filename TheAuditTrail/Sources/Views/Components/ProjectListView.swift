import SwiftUI

struct ProjectListView: View {
    @EnvironmentObject var projectVM: ProjectViewModel

    var body: some View {
        NavigationStack {
            List {
                if projectVM.projects.isEmpty && !projectVM.isLoading {
                    ContentUnavailableView(
                        "No Projects",
                        systemImage: "folder.badge.plus",
                        description: Text("Create your first project to get started.")
                    )
                }

                ForEach(projectVM.projects) { project in
                    NavigationLink(value: project) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(project.title)
                                .font(.headline)
                            if let address = project.address {
                                Text(address)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            HStack {
                                Text(project.status.rawValue.capitalized)
                                    .font(.caption2)
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(Color.blue.opacity(0.1))
                                    .cornerRadius(4)

                                if project.baseQuoteText != nil {
                                    Label("Quote", systemImage: "doc.fill")
                                        .font(.caption2)
                                        .foregroundStyle(.green)
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle("Projects")
            .navigationDestination(for: Project.self) { project in
                ProjectDetailView(project: project)
            }
            .overlay {
                if projectVM.isLoading {
                    ProgressView()
                }
            }
        }
    }
}

struct ProjectDetailView: View {
    let project: Project
    @EnvironmentObject var projectVM: ProjectViewModel
    @State private var showDocumentPicker = false

    var body: some View {
        List {
            Section("Details") {
                LabeledContent("Status", value: project.status.rawValue.capitalized)
                if let address = project.address {
                    LabeledContent("Address", value: address)
                }
                if let amount = project.totalOriginalAmount {
                    LabeledContent("Original Quote", value: "$\(amount)")
                }
            }

            Section("Base Quote PDF") {
                if project.baseQuotePDFURL != nil {
                    Label("Quote uploaded", systemImage: "checkmark.circle.fill")
                        .foregroundStyle(.green)
                } else {
                    Button("Upload Base Quote PDF") {
                        showDocumentPicker = true
                    }
                }
            }

            Section("Actions") {
                NavigationLink("Record Voice Notes") {
                    ListenerView()
                }
            }
        }
        .navigationTitle(project.title)
    }
}
