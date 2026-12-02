import Foundation

/// Actor-isolated cancellation token shared between ArchiverEngine and worker tasks.
/// Guarantees safe concurrent reads/writes without NSLock or data races.
actor CancellationToken {
    private(set) var isCancelled: Bool = false
    private(set) var isPaused: Bool = false

    func cancel() {
        isCancelled = true
        isPaused = false
    }

    func pause() {
        guard !isCancelled else { return }
        isPaused = true
    }

    func resume() {
        isPaused = false
    }

    func reset() {
        isCancelled = false
        isPaused = false
    }

    func shouldWait() -> Bool {
        return isPaused && !isCancelled
    }
}
