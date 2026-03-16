import Foundation
import SwiftData

// MARK: - Protocol

protocol OfflineCacheServiceProtocol {
    func cacheTranscript(
        projectID: UUID,
        recordedBy: UUID,
        audioFilePath: String,
        transcriptText: String,
        durationSeconds: Int,
        in context: ModelContext
    ) throws

    func getUnsyncedTranscripts(in context: ModelContext) throws -> [CachedTranscript]
    func markTranscriptSynced(_ localID: UUID, in context: ModelContext) throws

    func cacheChangeOrder(
        projectID: UUID,
        title: String,
        summary: String,
        tasks: [NewTask],
        totalAmount: Double,
        in context: ModelContext
    ) throws

    func getUnsyncedChangeOrders(in context: ModelContext) throws -> [CachedChangeOrder]
    func markChangeOrderSynced(_ localID: UUID, in context: ModelContext) throws
}

// MARK: - Implementation

final class OfflineCacheService: OfflineCacheServiceProtocol {

    func cacheTranscript(
        projectID: UUID,
        recordedBy: UUID,
        audioFilePath: String,
        transcriptText: String,
        durationSeconds: Int,
        in context: ModelContext
    ) throws {
        let cached = CachedTranscript(
            projectID: projectID,
            recordedBy: recordedBy,
            audioFilePath: audioFilePath,
            transcriptText: transcriptText,
            durationSeconds: durationSeconds
        )
        context.insert(cached)
        try context.save()
        SentryLogger.breadcrumb("Transcript cached locally", category: "offline")
    }

    func getUnsyncedTranscripts(in context: ModelContext) throws -> [CachedTranscript] {
        let predicate = #Predicate<CachedTranscript> { $0.isSynced == false }
        let descriptor = FetchDescriptor<CachedTranscript>(predicate: predicate)
        return try context.fetch(descriptor)
    }

    func markTranscriptSynced(_ localID: UUID, in context: ModelContext) throws {
        let predicate = #Predicate<CachedTranscript> { $0.localID == localID }
        let descriptor = FetchDescriptor<CachedTranscript>(predicate: predicate)
        if let cached = try context.fetch(descriptor).first {
            cached.isSynced = true
            try context.save()
        }
    }

    func cacheChangeOrder(
        projectID: UUID,
        title: String,
        summary: String,
        tasks: [NewTask],
        totalAmount: Double,
        in context: ModelContext
    ) throws {
        let tasksJSON = try JSONEncoder().encode(tasks)
        let cached = CachedChangeOrder(
            projectID: projectID,
            title: title,
            summary: summary,
            newTasksJSON: tasksJSON,
            totalAdditionalAmount: totalAmount
        )
        context.insert(cached)
        try context.save()
        SentryLogger.breadcrumb("Change order cached locally", category: "offline")
    }

    func getUnsyncedChangeOrders(in context: ModelContext) throws -> [CachedChangeOrder] {
        let predicate = #Predicate<CachedChangeOrder> { $0.isSynced == false }
        let descriptor = FetchDescriptor<CachedChangeOrder>(predicate: predicate)
        return try context.fetch(descriptor)
    }

    func markChangeOrderSynced(_ localID: UUID, in context: ModelContext) throws {
        let predicate = #Predicate<CachedChangeOrder> { $0.localID == localID }
        let descriptor = FetchDescriptor<CachedChangeOrder>(predicate: predicate)
        if let cached = try context.fetch(descriptor).first {
            cached.isSynced = true
            try context.save()
        }
    }
}
