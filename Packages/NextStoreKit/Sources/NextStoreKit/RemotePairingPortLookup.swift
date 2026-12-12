import Foundation

/// Share a Bonjour lookup across peer probes and the operation retry. A forced
/// endpoint refresh should not start a new browse for every tunnel candidate.
public actor RemotePairingPortLookup {
    private var inFlight: Task<UInt16?, Never>?
    private var lastResult: UInt16?
    private var finishedAt: TimeInterval?
    private let now: @Sendable () -> TimeInterval

    public init(now: @escaping @Sendable () -> TimeInterval = { ProcessInfo.processInfo.systemUptime }) {
        self.now = now
    }

    public func resolve(retryingFailedPort failedPort: UInt16? = nil, _ lookup: @escaping @Sendable () async -> UInt16?) async -> UInt16? {
        if let inFlight { return await inFlight.value }
        // Readiness gets one fresh attempt if early discovery missed or returned the port that just failed.
        if let finishedAt, now() - finishedAt < 5,
           failedPort == nil || (lastResult != nil && lastResult != failedPort) {
            return lastResult
        }
        let task = Task { await lookup() }
        inFlight = task
        let result = await task.value
        lastResult = result
        finishedAt = now()
        inFlight = nil
        return result
    }
}
