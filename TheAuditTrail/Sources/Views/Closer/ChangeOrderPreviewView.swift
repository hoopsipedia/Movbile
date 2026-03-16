import SwiftUI

/// Module C View: The Closer - Change order preview with tap-to-sign.
struct ChangeOrderPreviewView: View {
    let changeOrder: ChangeOrder
    let signatureLink: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Header
            HStack {
                VStack(alignment: .leading) {
                    Text("Change Order")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text(changeOrder.title)
                        .font(.title3.bold())
                }
                Spacer()
                StatusBadge(status: changeOrder.status)
            }

            Divider()

            // Summary
            Text(changeOrder.summary)
                .font(.body)

            // Tasks
            VStack(alignment: .leading, spacing: 8) {
                Text("New Work Items")
                    .font(.headline)

                ForEach(changeOrder.newTasks) { task in
                    HStack {
                        VStack(alignment: .leading) {
                            Text(task.description)
                                .font(.subheadline)
                        }
                        Spacer()
                        Text("$\(task.estimatedCost as NSDecimalNumber)")
                            .font(.subheadline.bold())
                    }
                    .padding(.vertical, 4)
                    Divider()
                }
            }

            // Total
            HStack {
                Text("Total Additional")
                    .font(.headline)
                Spacer()
                Text("$\(changeOrder.totalAdditionalAmount as NSDecimalNumber)")
                    .font(.title3.bold())
                    .foregroundStyle(.green)
            }
            .padding(.vertical, 8)

            // Tap to Sign
            if let link = signatureLink {
                VStack(spacing: 8) {
                    Button(action: {
                        // Open signature link
                        if let url = URL(string: link) {
                            // UIApplication.shared.open(url)
                            _ = url // Placeholder for actual deep link
                        }
                    }) {
                        HStack {
                            Image(systemName: "signature")
                            Text("Tap to Sign")
                        }
                        .frame(maxWidth: .infinity)
                        .padding()
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(.blue)

                    Text("Send this link to the homeowner for approval")
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    // Share button
                    ShareLink(item: link) {
                        HStack {
                            Image(systemName: "square.and.arrow.up")
                            Text("Share Signing Link")
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                }
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(16)
        .shadow(radius: 2)
    }
}

struct StatusBadge: View {
    let status: ChangeOrder.ChangeOrderStatus

    var body: some View {
        Text(status.rawValue.replacingOccurrences(of: "_", with: " ").capitalized)
            .font(.caption2.bold())
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(backgroundColor)
            .foregroundStyle(foregroundColor)
            .cornerRadius(8)
    }

    private var backgroundColor: Color {
        switch status {
        case .draft: return .gray.opacity(0.2)
        case .pendingSignature: return .orange.opacity(0.2)
        case .signed: return .green.opacity(0.2)
        case .rejected: return .red.opacity(0.2)
        }
    }

    private var foregroundColor: Color {
        switch status {
        case .draft: return .gray
        case .pendingSignature: return .orange
        case .signed: return .green
        case .rejected: return .red
        }
    }
}
