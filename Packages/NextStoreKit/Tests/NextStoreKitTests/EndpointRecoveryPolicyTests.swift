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

    func testRefreshAfterStartRequiresUnconfiguredRemotePairingWithLocalVPN() {
        XCTAssertTrue(
            EndpointRecoveryPolicy.shouldRefreshAfterStart(wasUnconfigured: true, isRemotePairing: true, usesLocalVPN: true)
        )
        XCTAssertFalse(
            EndpointRecoveryPolicy.shouldRefreshAfterStart(wasUnconfigured: false, isRemotePairing: true, usesLocalVPN: true)
        )
        XCTAssertFalse(
            EndpointRecoveryPolicy.shouldRefreshAfterStart(wasUnconfigured: true, isRemotePairing: false, usesLocalVPN: true)
        )
        XCTAssertFalse(
            EndpointRecoveryPolicy.shouldRefreshAfterStart(wasUnconfigured: true, isRemotePairing: true, usesLocalVPN: false)
        )
    }

    func testVPNFailureRetryRequiresReadinessLocalVPNAndNoPortOverride() {
        XCTAssertTrue(
            EndpointRecoveryPolicy.shouldRetryVPNFailure(isReadinessCheck: true, usesLocalVPN: true, hasPortOverride: false)
        )
        XCTAssertFalse(
            EndpointRecoveryPolicy.shouldRetryVPNFailure(isReadinessCheck: false, usesLocalVPN: true, hasPortOverride: false)
        )
        XCTAssertFalse(
            EndpointRecoveryPolicy.shouldRetryVPNFailure(isReadinessCheck: true, usesLocalVPN: false, hasPortOverride: false)
        )
        XCTAssertFalse(
            EndpointRecoveryPolicy.shouldRetryVPNFailure(isReadinessCheck: true, usesLocalVPN: true, hasPortOverride: true)
        )
    }
}
