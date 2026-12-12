import Foundation
import XCTest
@testable import NextStoreKit

private final class MutableTime: @unchecked Sendable {
    private let lock = NSLock()
    private var current: TimeInterval

    init(_ current: TimeInterval) {
        self.current = current
    }

    var value: TimeInterval {
        get {
            lock.lock()
            defer { lock.unlock() }
            return current
        }
        set {
            lock.lock()
            current = newValue
            lock.unlock()
        }
    }
}

private actor LookupCallCounter {
    private(set) var value = 0

    func increment() {
        value += 1
    }
}

final class RemotePairingPortLookupTests: XCTestCase {
    func testSuccessfulLookupIsCachedWithinFiveSeconds() async {
        let lookup = RemotePairingPortLookup(now: { 100 })

        let first = await lookup.resolve {
            UInt16(49159)
        }
        let second = await lookup.resolve {
            XCTFail("The cached lookup must not run again within five seconds")
            return UInt16(49152)
        }

        XCTAssertEqual(first, 49159)
        XCTAssertEqual(second, 49159)
    }

    func testNegativeLookupIsCachedUntilFiveSecondsExpire() async {
        let time = MutableTime(100)
        let counter = LookupCallCounter()
        let lookup = RemotePairingPortLookup(now: { time.value })

        let first = await lookup.resolve {
            await counter.increment()
            return nil
        }
        time.value = 104
        let second = await lookup.resolve {
            await counter.increment()
            return UInt16(53544)
        }
        let callsBeforeExpiry = await counter.value
        time.value = 105
        let third = await lookup.resolve {
            await counter.increment()
            return UInt16(53544)
        }
        let callsAfterExpiry = await counter.value

        XCTAssertNil(first)
        XCTAssertNil(second)
        XCTAssertEqual(callsBeforeExpiry, 1)
        XCTAssertEqual(third, 53544)
        XCTAssertEqual(callsAfterExpiry, 2)
    }

    func testReadinessCanRecoverFromEarlyMissOrStalePort() async {
        for initial in [nil, UInt16(49152)] {
            let lookup = RemotePairingPortLookup(now: { 100 })
            _ = await lookup.resolve { initial }
            let retry = await lookup.resolve(retryingFailedPort: 49152) { 49159 }
            XCTAssertEqual(retry, 49159)
            let concurrentFailure = await lookup.resolve(retryingFailedPort: 49152) { XCTFail("Already recovered"); return nil }
            XCTAssertEqual(concurrentFailure, 49159)
        }
    }

    func testConcurrentLookupsShareTheInFlightLookup() async {
        let counter = LookupCallCounter()
        let gate = AsyncStream<Void>.makeStream()
        let lookup = RemotePairingPortLookup(now: { 100 })
        let started = expectation(description: "First lookup started")

        async let first = lookup.resolve {
            await counter.increment()
            started.fulfill()
            for await _ in gate.stream { break }
            return UInt16(49159)
        }
        await fulfillment(of: [started], timeout: 2)
        async let second = lookup.resolve {
            await counter.increment()
            return UInt16(49152)
        }
        await Task.yield()
        gate.continuation.finish()

        let firstResult = await first
        let secondResult = await second
        let callCount = await counter.value

        XCTAssertEqual(firstResult, 49159)
        XCTAssertEqual(secondResult, 49159)
        XCTAssertEqual(callCount, 1)
    }
}
