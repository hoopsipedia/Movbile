import SwiftUI

/// Module A View: The Listener - Voice recording interface.
struct ListenerView: View {
    @EnvironmentObject var listenerVM: ListenerViewModel
    @EnvironmentObject var auditorVM: AuditorViewModel
    @EnvironmentObject var projectVM: ProjectViewModel

    var body: some View {
        NavigationStack {
            VStack(spacing: 24) {
                // Project Picker
                if !projectVM.projects.isEmpty {
                    Picker("Project", selection: $projectVM.selectedProject) {
                        Text("Select Project").tag(nil as Project?)
                        ForEach(projectVM.projects) { project in
                            Text(project.title).tag(project as Project?)
                        }
                    }
                    .pickerStyle(.menu)
                    .padding(.horizontal)
                }

                Spacer()

                // Recording Controls
                VStack(spacing: 16) {
                    // Duration display
                    Text(formatDuration(listenerVM.recordingDuration))
                        .font(.system(size: 48, weight: .light, design: .monospaced))
                        .foregroundStyle(listenerVM.isRecording ? .red : .primary)

                    // Record Button
                    Button(action: {
                        if listenerVM.isRecording {
                            listenerVM.stopRecording()
                        } else {
                            listenerVM.startRecording()
                        }
                    }) {
                        Circle()
                            .fill(listenerVM.isRecording ? .red : .blue)
                            .frame(width: 80, height: 80)
                            .overlay {
                                Image(systemName: listenerVM.isRecording ? "stop.fill" : "mic.fill")
                                    .font(.title)
                                    .foregroundStyle(.white)
                            }
                    }

                    Text(listenerVM.isRecording ? "Tap to Stop" : "Tap to Record")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                // Transcribe Button
                if listenerVM.lastRecordingURL != nil && !listenerVM.isRecording {
                    Button("Transcribe Recording") {
                        Task {
                            await listenerVM.transcribeLastRecording()
                        }
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(listenerVM.isTranscribing)

                    if listenerVM.isTranscribing {
                        ProgressView("Transcribing...")
                    }
                }

                // Transcript Display
                if !listenerVM.transcriptText.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Transcript")
                            .font(.headline)

                        ScrollView {
                            Text(listenerVM.transcriptText)
                                .font(.body)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                        .frame(maxHeight: 150)
                        .padding()
                        .background(Color(.systemGray6))
                        .cornerRadius(12)

                        // Audit button
                        if let project = projectVM.selectedProject,
                           project.baseQuoteText != nil {
                            NavigationLink("Run Audit Comparison") {
                                AuditorView(transcript: listenerVM.transcriptText)
                            }
                            .buttonStyle(.borderedProminent)
                            .tint(.orange)
                        }
                    }
                    .padding(.horizontal)
                }

                // Error display
                if let error = listenerVM.errorMessage {
                    Text(error)
                        .foregroundStyle(.red)
                        .font(.caption)
                        .padding(.horizontal)
                }
            }
            .navigationTitle("Record")
        }
    }

    private func formatDuration(_ duration: TimeInterval) -> String {
        let minutes = Int(duration) / 60
        let seconds = Int(duration) % 60
        let tenths = Int((duration - Double(Int(duration))) * 10)
        return String(format: "%02d:%02d.%d", minutes, seconds, tenths)
    }
}
