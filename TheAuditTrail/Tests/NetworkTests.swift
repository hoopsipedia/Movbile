import XCTest
@testable import TheAuditTrail

/// Chaos Monkey Tests: Networking & Retry Policy
final class NetworkTests: XCTestCase {

    // MARK: - Retry Policy

    func testRetryPolicyDefaults() {
        let policy = RetryPolicy.default
        XCTAssertEqual(policy.maxRetries, 3)
        XCTAssertEqual(policy.baseDelay, 1.0)
        XCTAssertEqual(policy.maxDelay, 30.0)
    }

    func testRetryPolicySuccessOnFirstAttempt() async throws {
        let policy = RetryPolicy(maxRetries: 3, baseDelay: 0.01, maxDelay: 0.1)
        var attempts = 0

        let result = try await policy.execute {
            attempts += 1
            return "success"
        }

        XCTAssertEqual(result, "success")
        XCTAssertEqual(attempts, 1)
    }

    func testRetryPolicyRetriesOnFailure() async throws {
        let policy = RetryPolicy(maxRetries: 3, baseDelay: 0.01, maxDelay: 0.1)
        var attempts = 0

        let result = try await policy.execute {
            attempts += 1
            if attempts < 3 {
                throw NetworkError.timeout
            }
            return "success after retries"
        }

        XCTAssertEqual(result, "success after retries")
        XCTAssertEqual(attempts, 3)
    }

    func testRetryPolicyExhaustsRetries() async {
        let policy = RetryPolicy(maxRetries: 2, baseDelay: 0.01, maxDelay: 0.1)
        var attempts = 0

        do {
            let _: String = try await policy.execute {
                attempts += 1
                throw NetworkError.timeout
            }
            XCTFail("Should have thrown after exhausting retries")
        } catch {
            XCTAssertEqual(attempts, 3) // initial + 2 retries
            XCTAssertTrue(error is NetworkError)
        }
    }

    // MARK: - Mock Network Service

    /// Chaos Monkey Test #3: API Timeout handling
    func testNetworkServiceTimeout() async {
        let service = MockNetworkService()
        service.simulateTimeout = true

        do {
            let _: [String] = try await service.request(
                url: "https://api.test.com/data",
                method: .get,
                headers: [:],
                body: nil,
                retryPolicy: .default
            )
            XCTFail("Should have thrown timeout")
        } catch {
            XCTAssertTrue(error is NetworkError)
            if case NetworkError.timeout = error {
                // Expected
            } else {
                XCTFail("Expected timeout error")
            }
        }
    }

    func testNetworkServiceSuccess() async throws {
        let service = MockNetworkService()
        service.responseData = ["item1", "item2"] as [String]

        let result: [String] = try await service.request(
            url: "https://api.test.com/data",
            method: .get,
            headers: [:],
            body: nil,
            retryPolicy: .default
        )

        XCTAssertEqual(result.count, 2)
        XCTAssertEqual(service.requestCount, 1)
    }

    func testNetworkServiceTracksURL() async throws {
        let service = MockNetworkService()
        service.responseData = "ok" as String

        let _: String = try await service.request(
            url: "https://api.test.com/endpoint",
            method: .post,
            headers: [:],
            body: nil,
            retryPolicy: .default
        )

        XCTAssertEqual(service.lastURL, "https://api.test.com/endpoint")
    }

    // MARK: - Network Error

    func testNetworkErrorDescriptions() {
        XCTAssertNotNil(NetworkError.invalidURL.errorDescription)
        XCTAssertNotNil(NetworkError.timeout.errorDescription)
        XCTAssertNotNil(NetworkError.noConnection.errorDescription)
        XCTAssertNotNil(NetworkError.httpError(statusCode: 404, data: nil).errorDescription)
        XCTAssertNotNil(NetworkError.unknown.errorDescription)
    }
}
