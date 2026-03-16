import XCTest
@testable import TheAuditTrail

/// Chaos Monkey Tests: Module A - The Listener
final class ListenerTests: XCTestCase {

    // MARK: - Audio Recording Tests

    func testStartAndStopRecording() throws {
        let audioService = MockAudioService()
        let result = try audioService.startRecording()
        XCTAssertTrue(audioService.isRecording)
        XCTAssertTrue(FileManager.default.fileExists(atPath: result.path))

        let stopped = audioService.stopRecording()
        XCTAssertFalse(audioService.isRecording)
        XCTAssertNotNil(stopped)
    }

    func testMicrophonePermissionDenied() {
        let audioService = MockAudioService()
        audioService.shouldFailStart = true

        XCTAssertThrowsError(try audioService.startRecording()) { error in
            XCTAssertTrue(error is AudioError)
            if let audioError = error as? AudioError {
                switch audioError {
                case .microphonePermissionDenied:
                    break // Expected
                default:
                    XCTFail("Expected microphonePermissionDenied, got \(audioError)")
                }
            }
        }
    }

    /// Chaos Monkey Test #1: Interrupted audio recordings
    func testInterruptedAudioRecording() throws {
        let audioService = MockAudioService()
        let url = try audioService.startRecording()
        audioService.simulateInterruption = true

        XCTAssertThrowsError(try audioService.getAudioData(from: url)) { error in
            XCTAssertTrue(error is AudioError)
        }
    }

    func testStopRecordingWhenNotRecording() {
        let audioService = MockAudioService()
        let result = audioService.stopRecording()
        XCTAssertNil(result)
    }

    func testGetAudioDataFromMissingFile() {
        let audioService = MockAudioService()
        let fakeURL = FileManager.default.temporaryDirectory.appendingPathComponent("nonexistent.m4a")

        XCTAssertThrowsError(try audioService.getAudioData(from: fakeURL)) { error in
            XCTAssertTrue(error is AudioError)
        }
    }

    // MARK: - Transcription Tests

    func testSuccessfulTranscription() async throws {
        let service = MockTranscriptionService()
        let transcript = try await service.transcribe(audioData: Data(count: 100), fileName: "test.m4a")
        XCTAssertFalse(transcript.isEmpty)
        XCTAssertTrue(transcript.contains("bathroom"))
    }

    func testEmptyTranscription() async {
        let service = MockTranscriptionService()
        service.shouldFail = true

        do {
            _ = try await service.transcribe(audioData: Data(count: 100), fileName: "test.m4a")
            XCTFail("Should have thrown")
        } catch {
            XCTAssertTrue(error is TranscriptionError)
        }
    }

    /// Chaos Monkey Test #3: API Timeout handling for transcription
    func testTranscriptionTimeout() async {
        let service = MockTranscriptionService()
        service.simulateTimeout = true

        do {
            _ = try await service.transcribe(audioData: Data(count: 100), fileName: "test.m4a")
            XCTFail("Should have thrown timeout")
        } catch {
            XCTAssertTrue(error is NetworkError)
            if let networkError = error as? NetworkError {
                switch networkError {
                case .timeout:
                    break // Expected
                default:
                    XCTFail("Expected timeout, got \(networkError)")
                }
            }
        }
    }

    // MARK: - ViewModel Tests

    @MainActor
    func testListenerViewModelRecordingFlow() {
        let audioService = MockAudioService()
        audioService.currentDuration = 5.0
        let transcriptionService = MockTranscriptionService()
        let cacheService = MockOfflineCacheService()

        let vm = ListenerViewModel(
            audioService: audioService,
            transcriptionService: transcriptionService,
            offlineCacheService: cacheService
        )

        vm.startRecording()
        XCTAssertTrue(vm.isRecording)
        XCTAssertNotNil(vm.lastRecordingURL)

        vm.stopRecording()
        XCTAssertFalse(vm.isRecording)
        XCTAssertEqual(vm.recordingDuration, 5.0)
    }

    @MainActor
    func testListenerViewModelTranscription() async {
        let audioService = MockAudioService()
        let transcriptionService = MockTranscriptionService()
        let cacheService = MockOfflineCacheService()

        let vm = ListenerViewModel(
            audioService: audioService,
            transcriptionService: transcriptionService,
            offlineCacheService: cacheService
        )

        vm.startRecording()
        vm.stopRecording()
        await vm.transcribeLastRecording()

        XCTAssertFalse(vm.transcriptText.isEmpty)
        XCTAssertNil(vm.errorMessage)
    }

    @MainActor
    func testListenerViewModelReset() {
        let audioService = MockAudioService()
        let transcriptionService = MockTranscriptionService()
        let cacheService = MockOfflineCacheService()

        let vm = ListenerViewModel(
            audioService: audioService,
            transcriptionService: transcriptionService,
            offlineCacheService: cacheService
        )

        vm.startRecording()
        vm.stopRecording()
        vm.reset()

        XCTAssertTrue(vm.transcriptText.isEmpty)
        XCTAssertNil(vm.lastRecordingURL)
        XCTAssertEqual(vm.recordingDuration, 0)
    }
}
