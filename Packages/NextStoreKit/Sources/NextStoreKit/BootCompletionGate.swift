import Foundation

public actor BootCompletionGate {
    enum State: Equatable, Sendable {
        case notStarted
        case inProgress
        case completed
    }

    private struct Waiter {
        let continuation: CheckedContinuation<Bool, Never>
        let timeout: Task<Void, Never>
    }

    private(set) var state: State = .notStarted
    private var waiters: [UUID: Waiter] = [:]
    private let sleep: @Sendable (UInt64) async throws -> Void

    public init() {
        self.sleep = { try await Task.sleep(nanoseconds: $0) }
    }

    init(sleep: @escaping @Sendable (UInt64) async throws -> Void) {
        self.sleep = sleep
    }

    public func run(_ operation: @Sendable () async throws -> Void) async rethrows {
        guard state == .notStarted else { return }
        state = .inProgress
        defer {
            state = .completed
            let pending = waiters.values
            waiters.removeAll()
            for waiter in pending {
                waiter.timeout.cancel()
                waiter.continuation.resume(returning: true)
            }
        }
        try await operation()
    }

    /// Returns true when the boot attempt finishes, regardless of whether it succeeded.
    public func wait(timeoutNanoseconds: UInt64) async -> Bool {
        if state == .completed { return true }
        guard timeoutNanoseconds > 0 else { return false }

        let id = UUID()
        return await withTaskCancellationHandler {
            await withCheckedContinuation { continuation in
                // Completion or cancellation can race with installing the continuation.
                if state == .completed {
                    continuation.resume(returning: true)
                    return
                }
                guard !Task.isCancelled else {
                    continuation.resume(returning: false)
                    return
                }

                let timeout = Task {
                    do {
                        try await self.sleep(timeoutNanoseconds)
                    } catch {
                        return
                    }
                    self.resumeWaiter(id, completed: false)
                }
                waiters[id] = Waiter(continuation: continuation, timeout: timeout)
            }
        } onCancel: {
            Task { await self.resumeWaiter(id, completed: false) }
        }
    }

    private func resumeWaiter(_ id: UUID, completed: Bool) {
        guard let waiter = waiters.removeValue(forKey: id) else { return }
        waiter.timeout.cancel()
        waiter.continuation.resume(returning: completed)
    }
}
