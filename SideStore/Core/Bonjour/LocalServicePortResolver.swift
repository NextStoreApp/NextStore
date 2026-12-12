//
//  LocalServicePortResolver.swift
//  SideStore
//
//  Copyright © 2026 NextStore. All rights reserved.
//

import Foundation
import Network
import Minimuxer
import NextStoreKit

/// Finds the port that this device's own instance of a Bonjour service advertises.
///
/// The port is read from the service's SRV record through `NetService`, the same way
/// Network Discovery shows it. A connection path is used only as a fallback, because
/// connecting to the service can stall when its host record points at an address the
/// app cannot reach. Instances advertised by other devices are never used.
enum LocalServicePortResolver {
    fileprivate struct Candidate {
        let name: String
        let type: String
        let domain: String
        let endpoint: NWEndpoint
        let isOnLoopbackInterface: Bool
    }

    fileprivate struct Resolution {
        let port: UInt16
        let addresses: [String]
        let source: String
    }

    static func resolvePort(ofType rawType: String, browseTimeout: TimeInterval, resolveTimeout: TimeInterval) async -> UInt16? {
        let type = rawType.hasSuffix(".") ? String(rawType.dropLast()) : rawType
        debugLog("[LocalServicePortResolver] browsing '\(type)' (browse: \(browseTimeout)s, resolve: \(resolveTimeout)s)")

        let candidates = await browse(type: type, timeout: browseTimeout)
        guard !candidates.isEmpty else {
            debugLog("[LocalServicePortResolver] no '\(type)' instances found")
            return nil
        }

        let instances = await withTaskGroup(of: LocalServicePortSelection.Instance?.self) { group in
            for candidate in candidates {
                group.addTask {
                    guard let resolution = await LocalServicePortResolver.resolve(candidate, timeout: resolveTimeout) else {
                        debugLog("[LocalServicePortResolver] candidate (loopback: \(candidate.isOnLoopbackInterface)) did not resolve")
                        return nil
                    }
                    debugLog("[LocalServicePortResolver] candidate (loopback: \(candidate.isOnLoopbackInterface)) resolved to port \(resolution.port) via \(resolution.source); \(resolution.addresses.count) addresses")
                    return LocalServicePortSelection.Instance(
                        name: candidate.name,
                        port: resolution.port,
                        isOnLoopbackInterface: candidate.isOnLoopbackInterface,
                        addresses: resolution.addresses
                    )
                }
            }

            var resolved: [LocalServicePortSelection.Instance] = []
            for await case let instance? in group {
                resolved.append(instance)
            }
            return resolved
        }

        let localAddresses = Set(
            Minimuxer.shared.network.activeInterfaces.flatMap { [$0.ip, $0.ipv6 ?? ""] }.filter { !$0.isEmpty }
        )
        let port = LocalServicePortSelection.selectPort(from: instances, localAddresses: localAddresses)
        if let port {
            debugLog("[LocalServicePortResolver] selected port \(port) for '\(type)' from \(instances.count) resolved of \(candidates.count) found")
        } else {
            debugLog("[LocalServicePortResolver] no instance of '\(type)' belongs to this device (\(instances.count) resolved of \(candidates.count) found)")
        }
        return port
    }

    private static func browse(type: String, timeout: TimeInterval) async -> [Candidate] {
        let parameters = NWParameters.tcp
        parameters.includePeerToPeer = true
        let browser = NWBrowser(for: .bonjour(type: type, domain: "local."), using: parameters)

        return await withCheckedContinuation { continuation in
            let collector = BrowseCollector(browser: browser, continuation: continuation)

            Task {
                try? await Task.sleep(nanoseconds: UInt64(timeout * 1_000_000_000))
                collector.finish()
            }

            browser.browseResultsChangedHandler = { results, _ in
                let candidates: [Candidate] = results.compactMap { result in
                    guard case .service(let name, let serviceType, let domain, _) = result.endpoint else { return nil }
                    return Candidate(
                        name: name,
                        type: serviceType,
                        domain: domain,
                        endpoint: result.endpoint,
                        isOnLoopbackInterface: result.interfaces.contains { $0.type == .loopback || $0.name.hasPrefix("lo") }
                    )
                }
                debugLog("[LocalServicePortResolver] browse results: \(candidates.count) candidates, \(candidates.filter { $0.isOnLoopbackInterface }.count) on loopback")
                collector.update(candidates)
            }

            browser.stateUpdateHandler = { state in
                if case .failed(let error) = state {
                    debugLog("[LocalServicePortResolver] browser failed: \(error)")
                    collector.finish()
                }
            }

            browser.start(queue: .global(qos: .userInitiated))
        }
    }

    private static func resolve(_ candidate: Candidate, timeout: TimeInterval) async -> Resolution? {
        await withCheckedContinuation { continuation in
            let resolver = InstanceResolver(continuation: continuation)
            resolver.start(candidate, timeout: timeout)

            Task {
                try? await Task.sleep(nanoseconds: UInt64(timeout * 1_000_000_000))
                resolver.finish(nil)
            }
        }
    }
}

private final class BrowseCollector: @unchecked Sendable {
    private let lock = NSLock()
    private var browser: NWBrowser?
    private var continuation: CheckedContinuation<[LocalServicePortResolver.Candidate], Never>?
    private var candidates: [LocalServicePortResolver.Candidate] = []

    init(browser: NWBrowser, continuation: CheckedContinuation<[LocalServicePortResolver.Candidate], Never>) {
        self.browser = browser
        self.continuation = continuation
    }

    func update(_ newCandidates: [LocalServicePortResolver.Candidate]) {
        lock.lock()
        candidates = newCandidates
        lock.unlock()

        // Only this device's instance is needed, so stop as soon as it shows up.
        if newCandidates.contains(where: { $0.isOnLoopbackInterface }) {
            finish()
        }
    }

    func finish() {
        lock.lock()
        let continuation = self.continuation
        self.continuation = nil
        let browser = self.browser
        self.browser = nil
        let candidates = self.candidates
        lock.unlock()

        browser?.cancel()
        continuation?.resume(returning: candidates)
    }
}

private final class InstanceResolver: NSObject, NetServiceDelegate, @unchecked Sendable {
    private let lock = NSLock()
    private var continuation: CheckedContinuation<LocalServicePortResolver.Resolution?, Never>?
    private var netService: NetService?
    private var connection: NWConnection?

    init(continuation: CheckedContinuation<LocalServicePortResolver.Resolution?, Never>) {
        self.continuation = continuation
    }

    func start(_ candidate: LocalServicePortResolver.Candidate, timeout: TimeInterval) {
        let type = candidate.type.hasSuffix(".") ? String(candidate.type.dropLast()) : candidate.type
        let domain = candidate.domain.isEmpty ? "local." : (candidate.domain.hasSuffix(".") ? candidate.domain : candidate.domain + ".")

        // NetService delivers its callbacks on the run loop it is scheduled on.
        DispatchQueue.main.async {
            let service = NetService(domain: domain, type: type, name: candidate.name)
            service.delegate = self

            self.lock.lock()
            guard self.continuation != nil else {
                self.lock.unlock()
                return
            }
            self.netService = service
            self.lock.unlock()

            service.schedule(in: .main, forMode: .common)
            service.resolve(withTimeout: timeout)
        }

        let parameters = NWParameters.tcp
        parameters.includePeerToPeer = true
        let connection = NWConnection(to: candidate.endpoint, using: parameters)

        lock.lock()
        self.connection = connection
        lock.unlock()

        connection.pathUpdateHandler = { [weak self] path in
            self?.finishIfResolved(path.remoteEndpoint, source: "connection path")
        }
        connection.stateUpdateHandler = { [weak self, weak connection] state in
            switch state {
            case .ready, .waiting:
                self?.finishIfResolved(connection?.currentPath?.remoteEndpoint, source: "connection \(state)")
            case .failed(let error):
                debugLog("[LocalServicePortResolver] connection candidate (loopback: \(candidate.isOnLoopbackInterface)) failed: \(error)")
            default:
                break
            }
        }
        connection.start(queue: .global(qos: .userInitiated))
    }

    // Only a resolved host and port is trusted; the local endpoint's port is our own.
    private func finishIfResolved(_ endpoint: NWEndpoint?, source: String) {
        guard case .hostPort(let host, let port)? = endpoint, port.rawValue > 0 else { return }
        finish(LocalServicePortResolver.Resolution(port: port.rawValue, addresses: ["\(host)"], source: source))
    }

    func finish(_ resolution: LocalServicePortResolver.Resolution?) {
        lock.lock()
        let continuation = self.continuation
        self.continuation = nil
        let service = self.netService
        self.netService = nil
        let connection = self.connection
        self.connection = nil
        lock.unlock()

        guard let continuation else { return }

        connection?.cancel()
        if let service {
            DispatchQueue.main.async {
                service.stop()
                service.delegate = nil
            }
        }
        continuation.resume(returning: resolution)
    }

    func netServiceDidResolveAddress(_ sender: NetService) {
        guard let port = UInt16(exactly: sender.port), port > 0 else { return }
        finish(LocalServicePortResolver.Resolution(
            port: port,
            addresses: BonjourDiscoveryManager.addressesFromNetService(sender),
            source: "SRV record"
        ))
    }

    func netService(_ sender: NetService, didNotResolve errorDict: [String: NSNumber]) {
        debugLog("[LocalServicePortResolver] SRV resolution failed: \(errorDict)")
    }
}
