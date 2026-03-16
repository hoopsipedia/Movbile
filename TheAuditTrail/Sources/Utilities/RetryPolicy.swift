import Foundation

/// Exponential backoff retry policy for network calls.
struct RetryPolicy {
    let maxRetries: Int
    let baseDelay: TimeInterval
    let maxDelay: TimeInterval

    static let `default` = RetryPolicy(maxRetries: 3, baseDelay: 1.0, maxDelay: 30.0)
    static let aggressive = RetryPolicy(maxRetries: 5, baseDelay: 0.5, maxDelay: 60.0)

    /// Execute an async operation with exponential backoff retry.
    func execute<T>(_ operation: @escaping () async throws -> T) async throws -> T {
        var lastError: Error?
        for attempt in 0...maxRetries {
            do {
                return try await operation()
            } catch {
                lastError = error
                SentryLogger.capture(error: error, context: [
                    "retry_attempt": attempt,
                    "max_retries": maxRetries
                ])

                if attempt < maxRetries {
                    let delay = min(baseDelay * pow(2.0, Double(attempt)), maxDelay)
                    let jitter = Double.random(in: 0...0.5)
                    try await Task.sleep(nanoseconds: UInt64((delay + jitter) * 1_000_000_000))
                }
            }
        }
        throw lastError ?? NetworkError.unknown
    }
}
