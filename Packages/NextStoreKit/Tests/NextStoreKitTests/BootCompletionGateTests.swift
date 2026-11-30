import XCTest
@testable import NextStoreKit

final class BootCompletionGateTests: XCTestCase {
    private enum BootError: Error {
        case failed
    }

    func testSuccessfulBootUnblocksAllWaitersAndWarmWaitReturnsImmediately() async {
        let registered = expectation(description: "Both boot waiters registered")
        registered.expectedFulfillmentCount = 2
        let gate = makeGate(registering: registered)
        let initialState = await gate.state
        XCTAssertEqual(initialState, .notStarted)

        async let first = gate.wait(timeoutNanoseconds: 5_000_000_000)
        async let second = gate.wait(timeoutNanoseconds: 5_000_000_000)
        await fulfillment(of: [registered], timeout: 2)

        await gate.run {
            let runningState = await gate.state
            XCTAssertEqual(runningState, .inProgress)
        }

        let results = await (first, second)
        XCTAssertTrue(results.0)
        XCTAssertTrue(results.1)
        let finalState = await gate.state
        XCTAssertEqual(finalState, .completed)
        let warmResult = await gate.wait(timeoutNanoseconds: 0)
        XCTAssertTrue(warmResult)
    }

    func testFailedBootStillUnblocksWaiter() async {
        let registered = expectation(description: "Boot waiter registered")
        let gate = makeGate(registering: registered)
        async let waiter = gate.wait(timeoutNanoseconds: 5_000_000_000)
        await fulfillment(of: [registered], timeout: 2)

        do {
            try await gate.run { throw BootError.failed }
            XCTFail("Expected the boot error to propagate")
        } catch BootError.failed {
        } catch {
            XCTFail("Unexpected boot error: \(error)")
        }

        let completed = await waiter
        XCTAssertTrue(completed)
        let finalState = await gate.state
        XCTAssertEqual(finalState, .completed)
    }

    func testWaitTimesOutWithoutFinishingBoot() async {
        let gate = BootCompletionGate()
        let completed = await gate.wait(timeoutNanoseconds: 1)
        XCTAssertFalse(completed)
        let state = await gate.state
        XCTAssertEqual(state, .notStarted)

        await gate.run {}
        let laterWait = await gate.wait(timeoutNanoseconds: 0)
        XCTAssertTrue(laterWait)
    }

    func testCancelledWaitDoesNotFinishBoot() async {
        let registered = expectation(description: "Boot waiter registered")
        let gate = makeGate(registering: registered)
        let ended = expectation(description: "Cancelled wait ends before its timeout")
        let waiter = Task {
            let completed = await gate.wait(timeoutNanoseconds: 5_000_000_000)
            ended.fulfill()
            return completed
        }
        await fulfillment(of: [registered], timeout: 2)

        waiter.cancel()
        await fulfillment(of: [ended], timeout: 2)
        let completed = await waiter.value
        XCTAssertFalse(completed)
        let state = await gate.state
        XCTAssertEqual(state, .notStarted)
    }

    private func makeGate(registering expectation: XCTestExpectation) -> BootCompletionGate {
        BootCompletionGate(sleep: { duration in
            expectation.fulfill()
            try await Task.sleep(nanoseconds: duration)
        })
    }
}
