import XCTest
@testable import TheAuditTrail

/// Tests: Authentication Flow
final class AuthTests: XCTestCase {

    @MainActor
    func testSignInSuccess() async {
        let service = MockAuthService()
        let vm = AuthViewModel(authService: service)

        await vm.signIn(email: "test@test.com", password: "password")

        XCTAssertTrue(vm.isAuthenticated)
        XCTAssertNotNil(vm.currentUser)
        XCTAssertNil(vm.errorMessage)
        XCTAssertFalse(vm.isLoading)
    }

    @MainActor
    func testSignInFailure() async {
        let service = MockAuthService()
        service.shouldFail = true
        let vm = AuthViewModel(authService: service)

        await vm.signIn(email: "bad@test.com", password: "wrong")

        XCTAssertFalse(vm.isAuthenticated)
        XCTAssertNil(vm.currentUser)
        XCTAssertNotNil(vm.errorMessage)
    }

    @MainActor
    func testSignUpSuccess() async {
        let service = MockAuthService()
        let vm = AuthViewModel(authService: service)

        await vm.signUp(email: "new@test.com", password: "password", fullName: "New User")

        XCTAssertTrue(vm.isAuthenticated)
        XCTAssertNotNil(vm.currentUser)
    }

    @MainActor
    func testSignOut() async {
        let service = MockAuthService()
        let vm = AuthViewModel(authService: service)

        await vm.signIn(email: "test@test.com", password: "password")
        XCTAssertTrue(vm.isAuthenticated)

        await vm.signOut()
        XCTAssertFalse(vm.isAuthenticated)
        XCTAssertNil(vm.currentUser)
    }
}
