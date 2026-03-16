import XCTest
@testable import TheAuditTrail

/// Tests: Model encoding/decoding
final class ModelTests: XCTestCase {

    func testNewTaskCodable() throws {
        let task = NewTask(description: "Install new wiring", estimatedCost: 2500)

        let encoder = JSONEncoder()
        let data = try encoder.encode(task)

        let decoder = JSONDecoder()
        let decoded = try decoder.decode(NewTask.self, from: data)

        XCTAssertEqual(decoded.description, task.description)
        XCTAssertEqual(decoded.estimatedCost, task.estimatedCost)
    }

    func testChangeOrderStatusValues() {
        XCTAssertEqual(ChangeOrder.ChangeOrderStatus.draft.rawValue, "draft")
        XCTAssertEqual(ChangeOrder.ChangeOrderStatus.pendingSignature.rawValue, "pending_signature")
        XCTAssertEqual(ChangeOrder.ChangeOrderStatus.signed.rawValue, "signed")
        XCTAssertEqual(ChangeOrder.ChangeOrderStatus.rejected.rawValue, "rejected")
    }

    func testProjectStatusValues() {
        XCTAssertEqual(Project.ProjectStatus.active.rawValue, "active")
        XCTAssertEqual(Project.ProjectStatus.completed.rawValue, "completed")
        XCTAssertEqual(Project.ProjectStatus.archived.rawValue, "archived")
    }

    func testUserRoleValues() {
        XCTAssertEqual(AppUser.UserRole.contractor.rawValue, "contractor")
        XCTAssertEqual(AppUser.UserRole.homeowner.rawValue, "homeowner")
        XCTAssertEqual(AppUser.UserRole.admin.rawValue, "admin")
    }

    func testAuditComparisonCodable() throws {
        let comparison = AuditComparison(
            originalScope: ["Task A"],
            spokenItems: ["Task A", "Task B"],
            newItems: [
                IdentifiedNewTask(description: "Task B", reasoning: "Not in scope", suggestedCost: 1000)
            ],
            matchedItems: ["Task A"],
            confidence: 0.95
        )

        let data = try JSONEncoder().encode(comparison)
        let decoded = try JSONDecoder().decode(AuditComparison.self, from: data)

        XCTAssertEqual(decoded.newItems.count, 1)
        XCTAssertEqual(decoded.matchedItems.count, 1)
        XCTAssertEqual(decoded.confidence, 0.95)
    }

    func testIdentifiedNewTaskCodable() throws {
        let task = IdentifiedNewTask(
            description: "New electrical panel",
            reasoning: "Not mentioned in original quote",
            suggestedCost: 3500
        )

        let data = try JSONEncoder().encode(task)
        let decoded = try JSONDecoder().decode(IdentifiedNewTask.self, from: data)

        XCTAssertEqual(decoded.description, task.description)
        XCTAssertEqual(decoded.reasoning, task.reasoning)
        XCTAssertEqual(decoded.suggestedCost, 3500)
    }

    func testIdentifiedNewTaskNilCost() throws {
        let task = IdentifiedNewTask(
            description: "Unknown work",
            reasoning: "Needs estimate",
            suggestedCost: nil
        )

        let data = try JSONEncoder().encode(task)
        let decoded = try JSONDecoder().decode(IdentifiedNewTask.self, from: data)

        XCTAssertNil(decoded.suggestedCost)
    }
}
