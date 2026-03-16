import XCTest
@testable import TheAuditTrail

/// Chaos Monkey Tests: Module B - The Auditor
final class AuditorTests: XCTestCase {

    // MARK: - Comparison Tests

    func testSuccessfulComparison() async throws {
        let service = MockAuditorService()

        let result = try await service.compareTranscriptToQuote(
            transcript: "We need a new bathroom and PEX piping",
            baseQuoteText: "Kitchen remodel, countertops, backsplash"
        )

        XCTAssertEqual(result.newItems.count, 2)
        XCTAssertEqual(result.matchedItems.count, 3)
        XCTAssertGreaterThan(result.confidence, 0.8)
    }

    func testComparisonIdentifiesNewItems() async throws {
        let service = MockAuditorService()

        let result = try await service.compareTranscriptToQuote(
            transcript: "Add second floor bathroom",
            baseQuoteText: "Kitchen remodel"
        )

        let descriptions = result.newItems.map { $0.description }
        XCTAssertTrue(descriptions.contains("Add second floor bathroom"))
        XCTAssertTrue(descriptions.contains("Replace copper piping with PEX"))
    }

    func testComparisonFailure() async {
        let service = MockAuditorService()
        service.shouldFail = true

        do {
            _ = try await service.compareTranscriptToQuote(
                transcript: "test",
                baseQuoteText: "test"
            )
            XCTFail("Should have thrown")
        } catch {
            XCTAssertTrue(error is AuditorError)
        }
    }

    /// Chaos Monkey Test #3: API Timeout handling for auditor
    func testComparisonTimeout() async {
        let service = MockAuditorService()
        service.simulateTimeout = true

        do {
            _ = try await service.compareTranscriptToQuote(
                transcript: "test",
                baseQuoteText: "test"
            )
            XCTFail("Should have thrown timeout")
        } catch {
            XCTAssertTrue(error is NetworkError)
        }
    }

    /// Chaos Monkey Test #2: Corrupt PDF uploads
    func testCorruptPDFHandling() {
        let storageService = MockStorageService()

        // Empty data
        XCTAssertThrowsError(try storageService.extractTextFromPDF(data: Data())) { error in
            XCTAssertTrue(error is AuditorError)
        }

        // Invalid data (not a PDF)
        let invalidData = "This is not a PDF".data(using: .utf8)!
        XCTAssertThrowsError(try storageService.extractTextFromPDF(data: invalidData)) { error in
            XCTAssertTrue(error is AuditorError)
        }

        // Too small data
        let tinyData = Data([0x01, 0x02, 0x03])
        XCTAssertThrowsError(try storageService.extractTextFromPDF(data: tinyData)) { error in
            XCTAssertTrue(error is AuditorError)
        }
    }

    func testValidPDFExtraction() throws {
        let storageService = MockStorageService()
        let validPDF = "%PDF-1.4 some content here".data(using: .utf8)!
        let text = try storageService.extractTextFromPDF(data: validPDF)
        XCTAssertFalse(text.isEmpty)
    }

    // MARK: - ViewModel Tests

    @MainActor
    func testAuditorViewModelComparison() async {
        let service = MockAuditorService()
        let vm = AuditorViewModel(auditorService: service)

        await vm.runComparison(
            transcript: "We need a new bathroom",
            baseQuoteText: "Kitchen remodel"
        )

        XCTAssertNotNil(vm.comparison)
        XCTAssertEqual(vm.newItemCount, 2)
        XCTAssertNil(vm.errorMessage)
        XCTAssertFalse(vm.isComparing)
    }

    @MainActor
    func testAuditorViewModelEmptyInputs() async {
        let service = MockAuditorService()
        let vm = AuditorViewModel(auditorService: service)

        await vm.runComparison(transcript: "", baseQuoteText: "test")
        XCTAssertNotNil(vm.errorMessage)
        XCTAssertNil(vm.comparison)

        vm.reset()

        await vm.runComparison(transcript: "test", baseQuoteText: "")
        XCTAssertNotNil(vm.errorMessage)
        XCTAssertNil(vm.comparison)
    }

    @MainActor
    func testAuditorViewModelReset() async {
        let service = MockAuditorService()
        let vm = AuditorViewModel(auditorService: service)

        await vm.runComparison(
            transcript: "test",
            baseQuoteText: "test"
        )

        vm.reset()
        XCTAssertNil(vm.comparison)
        XCTAssertEqual(vm.newItemCount, 0)
        XCTAssertNil(vm.errorMessage)
    }
}
