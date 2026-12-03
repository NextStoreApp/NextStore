import XCTest
@testable import NextStoreKit

final class EndpointRecoveryPolicyTests: XCTestCase {
    func testPortChangeForcesRefresh() {
        XCTAssertTrue(
            EndpointRecoveryPolicy.shouldForceRefresh(portChanged: true, errorIsEndpointRelated: false)
        )
    }

    func testEndpointErrorForcesRefresh() {
        XCTAssertTrue(
            EndpointRecoveryPolicy.shouldForceRefresh(portChanged: false, errorIsEndpointRelated: true)
        )
    }

    func testUnrelatedErrorWithoutPortChangeDoesNotForceRefresh() {
        XCTAssertFalse(
            EndpointRecoveryPolicy.shouldForceRefresh(portChanged: false, errorIsEndpointRelated: false)
        )
    }
}
