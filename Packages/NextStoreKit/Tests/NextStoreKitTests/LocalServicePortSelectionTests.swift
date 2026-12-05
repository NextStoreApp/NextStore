import XCTest
@testable import NextStoreKit

final class LocalServicePortSelectionTests: XCTestCase {
    private typealias Instance = LocalServicePortSelection.Instance

    func testPrefersInstanceOnLoopbackInterfaceOverOtherDevices() {
        let instances = [
            Instance(name: "other", port: 49152, isOnLoopbackInterface: false, addresses: ["192.168.1.20"]),
            Instance(name: "this", port: 53544, isOnLoopbackInterface: true, addresses: ["169.254.72.254"]),
        ]

        XCTAssertEqual(LocalServicePortSelection.selectPort(from: instances, localAddresses: []), 53544)
    }

    func testRecognizesOwnInstanceByLoopbackAddress() {
        let instances = [
            Instance(name: "other", port: 49152, isOnLoopbackInterface: false, addresses: ["192.168.1.20"]),
            Instance(name: "this", port: 52639, isOnLoopbackInterface: false, addresses: ["169.254.72.254", "127.0.0.1"]),
        ]

        XCTAssertEqual(LocalServicePortSelection.selectPort(from: instances, localAddresses: []), 52639)
    }

    func testRecognizesOwnInstanceByScopedInterfaceAddress() {
        let instances = [
            Instance(name: "other", port: 49152, isOnLoopbackInterface: false, addresses: ["fe80::1%en0"]),
            Instance(name: "this", port: 52282, isOnLoopbackInterface: false, addresses: ["FE80::ABCD%en0"]),
        ]

        XCTAssertEqual(
            LocalServicePortSelection.selectPort(from: instances, localAddresses: ["fe80::abcd%en0", "192.168.1.157"]),
            52282
        )
    }

    func testUsesTheOnlyInstanceFound() {
        let instances = [
            Instance(name: "only", port: 53900, isOnLoopbackInterface: false, addresses: ["192.168.1.157"]),
        ]

        XCTAssertEqual(LocalServicePortSelection.selectPort(from: instances, localAddresses: []), 53900)
    }

    func testRejectsAmbiguousInstancesFromOtherDevices() {
        let instances = [
            Instance(name: "first", port: 49152, isOnLoopbackInterface: false, addresses: ["192.168.1.20"]),
            Instance(name: "second", port: 50000, isOnLoopbackInterface: false, addresses: ["192.168.1.21"]),
        ]

        XCTAssertNil(LocalServicePortSelection.selectPort(from: instances, localAddresses: ["192.168.1.157"]))
    }

    func testIgnoresInstancesWithoutAPort() {
        let instances = [
            Instance(name: "this", port: 0, isOnLoopbackInterface: true, addresses: ["127.0.0.1"]),
        ]

        XCTAssertNil(LocalServicePortSelection.selectPort(from: instances, localAddresses: []))
        XCTAssertNil(LocalServicePortSelection.selectPort(from: [], localAddresses: []))
    }
}
