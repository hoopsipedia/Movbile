import Foundation
import SwiftData

/// Offline-first: cached transcript for job sites with no connectivity.
@Model
final class CachedTranscript {
    @Attribute(.unique) var localID: UUID
    var projectID: UUID
    var recordedBy: UUID
    var audioFilePath: String
    var transcriptText: String
    var durationSeconds: Int
    var recordedAt: Date
    var isSynced: Bool

    init(
        localID: UUID = UUID(),
        projectID: UUID,
        recordedBy: UUID,
        audioFilePath: String,
        transcriptText: String,
        durationSeconds: Int,
        recordedAt: Date = Date(),
        isSynced: Bool = false
    ) {
        self.localID = localID
        self.projectID = projectID
        self.recordedBy = recordedBy
        self.audioFilePath = audioFilePath
        self.transcriptText = transcriptText
        self.durationSeconds = durationSeconds
        self.recordedAt = recordedAt
        self.isSynced = isSynced
    }
}

/// Offline-first: cached change order draft.
@Model
final class CachedChangeOrder {
    @Attribute(.unique) var localID: UUID
    var projectID: UUID
    var title: String
    var summary: String
    var newTasksJSON: Data
    var totalAdditionalAmount: Double
    var isSynced: Bool
    var createdAt: Date

    init(
        localID: UUID = UUID(),
        projectID: UUID,
        title: String,
        summary: String,
        newTasksJSON: Data = Data(),
        totalAdditionalAmount: Double = 0,
        isSynced: Bool = false,
        createdAt: Date = Date()
    ) {
        self.localID = localID
        self.projectID = projectID
        self.title = title
        self.summary = summary
        self.newTasksJSON = newTasksJSON
        self.totalAdditionalAmount = totalAdditionalAmount
        self.isSynced = isSynced
        self.createdAt = createdAt
    }
}
