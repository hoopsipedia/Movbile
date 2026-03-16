import XCTest
@testable import TheAuditTrail

/// Chaos Monkey Tests: Module C - The Closer
final class CloserTests: XCTestCase {

    // MARK: - Change Order Generation

    func testGenerateChangeOrder() async throws {
        let service = MockAuditorService()
        let comparison = service.mockComparison

        let (title, summary, tasks) = try await service.generateChangeOrder(
            comparison: comparison,
            projectTitle: "Kitchen Remodel"
        )

        XCTAssertFalse(title.isEmpty)
        XCTAssertFalse(summary.isEmpty)
        XCTAssertEqual(tasks.count, 2)
        XCTAssertTrue(tasks.allSatisfy { $0.estimatedCost >= 0 })
    }

    func testGenerateChangeOrderFailure() async {
        let service = MockAuditorService()
        service.shouldFail = true

        do {
            _ = try await service.generateChangeOrder(
                comparison: service.mockComparison,
                projectTitle: "Test"
            )
            XCTFail("Should have thrown")
        } catch {
            XCTAssertTrue(error is AuditorError)
        }
    }

    // MARK: - ViewModel Tests

    @MainActor
    func testCloserViewModelGenerateOrder() async {
        let networkService = MockNetworkService()
        let auditorService = MockAuditorService()
        let vm = CloserViewModel(
            networkService: networkService,
            auditorService: auditorService
        )

        await vm.generateChangeOrder(
            from: auditorService.mockComparison,
            projectID: UUID(),
            projectTitle: "Kitchen Remodel",
            createdBy: UUID()
        )

        XCTAssertNotNil(vm.changeOrder)
        XCTAssertNotNil(vm.signatureLink)
        XCTAssertEqual(vm.changeOrder?.status, .draft)
        XCTAssertEqual(vm.changeOrder?.newTasks.count, 2)
        XCTAssertNil(vm.errorMessage)
    }

    @MainActor
    func testCloserViewModelSignatureLink() async {
        let networkService = MockNetworkService()
        let auditorService = MockAuditorService()
        let vm = CloserViewModel(
            networkService: networkService,
            auditorService: auditorService
        )

        await vm.generateChangeOrder(
            from: auditorService.mockComparison,
            projectID: UUID(),
            projectTitle: "Test Project",
            createdBy: UUID()
        )

        XCTAssertNotNil(vm.signatureLink)
        XCTAssertTrue(vm.signatureLink!.hasPrefix("https://"))
        XCTAssertTrue(vm.signatureLink!.contains("sign"))
    }

    @MainActor
    func testCloserViewModelSendForSignature() async {
        let networkService = MockNetworkService()
        let auditorService = MockAuditorService()
        let vm = CloserViewModel(
            networkService: networkService,
            auditorService: auditorService
        )

        await vm.generateChangeOrder(
            from: auditorService.mockComparison,
            projectID: UUID(),
            projectTitle: "Test",
            createdBy: UUID()
        )

        await vm.sendForSignature()

        XCTAssertEqual(vm.changeOrder?.status, .pendingSignature)
        XCTAssertNotNil(vm.changeOrder?.signatureURL)
    }

    @MainActor
    func testCloserViewModelReset() async {
        let networkService = MockNetworkService()
        let auditorService = MockAuditorService()
        let vm = CloserViewModel(
            networkService: networkService,
            auditorService: auditorService
        )

        await vm.generateChangeOrder(
            from: auditorService.mockComparison,
            projectID: UUID(),
            projectTitle: "Test",
            createdBy: UUID()
        )

        vm.reset()
        XCTAssertNil(vm.changeOrder)
        XCTAssertNil(vm.signatureLink)
        XCTAssertNil(vm.errorMessage)
    }

    @MainActor
    func testCloserViewModelTotalCalculation() async {
        let networkService = MockNetworkService()
        let auditorService = MockAuditorService()
        let vm = CloserViewModel(
            networkService: networkService,
            auditorService: auditorService
        )

        await vm.generateChangeOrder(
            from: auditorService.mockComparison,
            projectID: UUID(),
            projectTitle: "Test",
            createdBy: UUID()
        )

        let expectedTotal = auditorService.mockComparison.newItems
            .compactMap { $0.suggestedCost }
            .reduce(Decimal.zero, +)

        XCTAssertEqual(vm.changeOrder?.totalAdditionalAmount, expectedTotal)
    }
}
