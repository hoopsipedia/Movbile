import SwiftUI

/// Module B View: The Auditor - Shows comparison results.
struct AuditorView: View {
    @EnvironmentObject var auditorVM: AuditorViewModel
    @EnvironmentObject var projectVM: ProjectViewModel
    @EnvironmentObject var closerVM: CloserViewModel
    @EnvironmentObject var authVM: AuthViewModel

    let transcript: String

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                // Run comparison
                if auditorVM.comparison == nil && !auditorVM.isComparing {
                    Button("Analyze for Scope Creep") {
                        Task {
                            if let quoteText = projectVM.selectedProject?.baseQuoteText {
                                await auditorVM.runComparison(
                                    transcript: transcript,
                                    baseQuoteText: quoteText
                                )
                            }
                        }
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(.orange)
                    .frame(maxWidth: .infinity)
                }

                if auditorVM.isComparing {
                    VStack(spacing: 12) {
                        ProgressView()
                        Text("Analyzing transcript against original quote...")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity)
                }

                // Results
                if let comparison = auditorVM.comparison {
                    // Confidence badge
                    HStack {
                        Text("Confidence")
                            .font(.caption)
                        Text("\(Int(comparison.confidence * 100))%")
                            .font(.caption.bold())
                            .padding(.horizontal, 8)
                            .padding(.vertical, 2)
                            .background(comparison.confidence > 0.8 ? Color.green.opacity(0.2) : Color.yellow.opacity(0.2))
                            .cornerRadius(8)
                    }

                    // New items (scope creep!)
                    if !comparison.newItems.isEmpty {
                        VStack(alignment: .leading, spacing: 12) {
                            HStack {
                                Image(systemName: "exclamationmark.triangle.fill")
                                    .foregroundStyle(.orange)
                                Text("Scope Creep Detected")
                                    .font(.headline)
                                Spacer()
                                Text("\(comparison.newItems.count) items")
                                    .font(.caption)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 4)
                                    .background(Color.orange.opacity(0.2))
                                    .cornerRadius(8)
                            }

                            ForEach(Array(comparison.newItems.enumerated()), id: \.offset) { _, item in
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(item.description)
                                        .font(.subheadline.bold())
                                    Text(item.reasoning)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                .padding()
                                .background(Color.orange.opacity(0.05))
                                .cornerRadius(8)
                            }
                        }

                        // Generate Change Order button
                        Button("Generate Change Order") {
                            Task {
                                if let project = projectVM.selectedProject,
                                   let userID = authVM.currentUser?.id {
                                    await closerVM.generateChangeOrder(
                                        from: comparison,
                                        projectID: project.id,
                                        projectTitle: project.title,
                                        createdBy: userID
                                    )
                                }
                            }
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(.green)
                        .frame(maxWidth: .infinity)
                    } else {
                        ContentUnavailableView(
                            "No Scope Creep",
                            systemImage: "checkmark.circle",
                            description: Text("All items match the original quote.")
                        )
                    }

                    // Matched items
                    if !comparison.matchedItems.isEmpty {
                        DisclosureGroup("Matched Items (\(comparison.matchedItems.count))") {
                            ForEach(comparison.matchedItems, id: \.self) { item in
                                HStack {
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundStyle(.green)
                                    Text(item)
                                        .font(.caption)
                                }
                            }
                        }
                    }
                }

                // Change Order Preview
                if let order = closerVM.changeOrder {
                    ChangeOrderPreviewView(changeOrder: order, signatureLink: closerVM.signatureLink)
                }

                if let error = auditorVM.errorMessage {
                    Text(error).foregroundStyle(.red).font(.caption)
                }
            }
            .padding()
        }
        .navigationTitle("Audit")
    }
}
