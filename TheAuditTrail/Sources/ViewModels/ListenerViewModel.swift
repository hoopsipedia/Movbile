import Foundation
import Combine

/// Module A ViewModel: The Listener - Voice recording + transcription.
@MainActor
final class ListenerViewModel: ObservableObject {
    @Published var isRecording = false
    @Published var recordingDuration: TimeInterval = 0
    @Published var transcriptText: String = ""
    @Published var isTranscribing = false
    @Published var errorMessage: String?
    @Published var lastRecordingURL: URL?

    private let audioService: AudioServiceProtocol
    private let transcriptionService: TranscriptionServiceProtocol
    private let offlineCacheService: OfflineCacheServiceProtocol
    private var timer: Timer?

    init(
        audioService: AudioServiceProtocol,
        transcriptionService: TranscriptionServiceProtocol,
        offlineCacheService: OfflineCacheServiceProtocol
    ) {
        self.audioService = audioService
        self.transcriptionService = transcriptionService
        self.offlineCacheService = offlineCacheService
    }

    func startRecording() {
        errorMessage = nil
        do {
            let url = try audioService.startRecording()
            lastRecordingURL = url
            isRecording = true
            recordingDuration = 0
            startTimer()
            SentryLogger.breadcrumb("User started recording", category: "listener")
        } catch {
            errorMessage = error.localizedDescription
            SentryLogger.capture(error: error, context: ["action": "start_recording"])
        }
    }

    func stopRecording() {
        stopTimer()
        guard let result = audioService.stopRecording() else {
            errorMessage = "No recording to stop"
            return
        }
        lastRecordingURL = result.url
        recordingDuration = result.duration
        isRecording = false
        SentryLogger.breadcrumb("User stopped recording, \(result.duration)s", category: "listener")
    }

    func transcribeLastRecording() async {
        guard let url = lastRecordingURL else {
            errorMessage = "No recording available"
            return
        }

        isTranscribing = true
        errorMessage = nil

        do {
            let audioData = try audioService.getAudioData(from: url)
            let text = try await transcriptionService.transcribe(
                audioData: audioData,
                fileName: url.lastPathComponent
            )
            transcriptText = text
        } catch {
            errorMessage = error.localizedDescription
            SentryLogger.capture(error: error, context: ["action": "transcribe"])
        }

        isTranscribing = false
    }

    func reset() {
        transcriptText = ""
        lastRecordingURL = nil
        recordingDuration = 0
        errorMessage = nil
    }

    // MARK: - Timer

    private func startTimer() {
        timer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.recordingDuration = self?.audioService.currentDuration ?? 0
            }
        }
    }

    private func stopTimer() {
        timer?.invalidate()
        timer = nil
    }
}
