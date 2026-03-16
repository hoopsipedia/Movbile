import Foundation
import AVFoundation

// MARK: - Protocol

protocol AudioServiceProtocol {
    var isRecording: Bool { get }
    var currentDuration: TimeInterval { get }
    func startRecording() throws -> URL
    func stopRecording() -> (url: URL, duration: TimeInterval)?
    func getAudioData(from url: URL) throws -> Data
}

// MARK: - Errors

enum AudioError: LocalizedError {
    case microphonePermissionDenied
    case recordingFailed(Error)
    case fileNotFound
    case interruptedRecording

    var errorDescription: String? {
        switch self {
        case .microphonePermissionDenied: return "Microphone permission denied"
        case .recordingFailed(let err): return "Recording failed: \(err.localizedDescription)"
        case .fileNotFound: return "Audio file not found"
        case .interruptedRecording: return "Recording was interrupted"
        }
    }
}

// MARK: - Implementation

final class AudioService: NSObject, AudioServiceProtocol, AVAudioRecorderDelegate {
    private var audioRecorder: AVAudioRecorder?
    private var recordingURL: URL?
    private var recordingStartTime: Date?
    private var wasInterrupted = false

    var isRecording: Bool {
        audioRecorder?.isRecording ?? false
    }

    var currentDuration: TimeInterval {
        guard let start = recordingStartTime else { return 0 }
        return Date().timeIntervalSince(start)
    }

    func startRecording() throws -> URL {
        let audioSession = AVAudioSession.sharedInstance()
        try audioSession.setCategory(.playAndRecord, mode: .default)
        try audioSession.setActive(true)

        let documentsPath = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let audioFilename = documentsPath.appendingPathComponent("\(UUID().uuidString).m4a")

        let settings: [String: Any] = [
            AVFormatIDKey: Int(kAudioFormatMPEG4AAC),
            AVSampleRateKey: 44100,
            AVNumberOfChannelsKey: 1,
            AVEncoderAudioQualityKey: AVAudioQuality.high.rawValue,
        ]

        audioRecorder = try AVAudioRecorder(url: audioFilename, settings: settings)
        audioRecorder?.delegate = self
        audioRecorder?.record()
        recordingURL = audioFilename
        recordingStartTime = Date()
        wasInterrupted = false

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleInterruption),
            name: AVAudioSession.interruptionNotification,
            object: nil
        )

        SentryLogger.breadcrumb("Recording started", category: "audio")
        return audioFilename
    }

    func stopRecording() -> (url: URL, duration: TimeInterval)? {
        guard let recorder = audioRecorder, let url = recordingURL else { return nil }
        let duration = currentDuration
        recorder.stop()
        audioRecorder = nil
        recordingStartTime = nil

        NotificationCenter.default.removeObserver(
            self,
            name: AVAudioSession.interruptionNotification,
            object: nil
        )

        SentryLogger.breadcrumb("Recording stopped, duration: \(duration)s", category: "audio")
        return (url, duration)
    }

    func getAudioData(from url: URL) throws -> Data {
        guard FileManager.default.fileExists(atPath: url.path) else {
            throw AudioError.fileNotFound
        }
        return try Data(contentsOf: url)
    }

    @objc private func handleInterruption(notification: Notification) {
        guard let userInfo = notification.userInfo,
              let typeValue = userInfo[AVAudioSessionInterruptionTypeKey] as? UInt,
              let type = AVAudioSession.InterruptionType(rawValue: typeValue)
        else { return }

        switch type {
        case .began:
            wasInterrupted = true
            SentryLogger.breadcrumb("Recording interrupted", category: "audio")
        case .ended:
            if let optionsValue = userInfo[AVAudioSessionInterruptionOptionKey] as? UInt {
                let options = AVAudioSession.InterruptionOptions(rawValue: optionsValue)
                if options.contains(.shouldResume) {
                    audioRecorder?.record()
                    SentryLogger.breadcrumb("Recording resumed after interruption", category: "audio")
                }
            }
        @unknown default:
            break
        }
    }

    // AVAudioRecorderDelegate
    func audioRecorderDidFinishRecording(_ recorder: AVAudioRecorder, successfully flag: Bool) {
        if !flag {
            SentryLogger.capture(error: AudioError.interruptedRecording)
        }
    }
}
