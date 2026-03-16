import Foundation

struct VoiceTranscript: Codable, Identifiable, Equatable {
    let id: UUID
    let projectID: UUID
    let recordedBy: UUID
    var audioURL: String?
    var transcriptText: String
    var durationSeconds: Int?
    let recordedAt: Date
    var syncedAt: Date?
    let createdAt: Date

    enum CodingKeys: String, CodingKey {
        case id
        case projectID = "project_id"
        case recordedBy = "recorded_by"
        case audioURL = "audio_url"
        case transcriptText = "transcript_text"
        case durationSeconds = "duration_seconds"
        case recordedAt = "recorded_at"
        case syncedAt = "synced_at"
        case createdAt = "created_at"
    }
}
