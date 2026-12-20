import Foundation
import os

enum ProcessEvent: Sendable {
    case stdout(String)
    case stderr(String)
    /// Always the last event, sent after all output has been delivered.
    case exited(Int32)
}

/// A child process whose output arrives line by line as an async stream.
final class RunningProcess: Sendable {
    let events: AsyncStream<ProcessEvent>

    private let processID: pid_t
    private let completion: Completion

    init(executable: URL, arguments: [String], environment: [String: String]) throws {
        let process = Process()
        process.executableURL = executable
        process.arguments = arguments
        process.environment = environment
        process.standardInput = FileHandle.nullDevice

        let stdout = Pipe()
        let stderr = Pipe()
        process.standardOutput = stdout
        process.standardError = stderr

        let (events, continuation) = AsyncStream.makeStream(of: ProcessEvent.self)
        let completion = Completion(continuation: continuation)
        process.terminationHandler = { completion.processExited(status: $0.terminationStatus) }

        try process.run()

        Self.readLines(from: stdout.fileHandleForReading, completion: completion) {
            continuation.yield(.stdout($0))
        }
        Self.readLines(from: stderr.fileHandleForReading, completion: completion) {
            continuation.yield(.stderr($0))
        }

        self.events = events
        self.completion = completion
        processID = process.processIdentifier
    }

    /// Ignores the output and returns the exit code.
    func waitForExit() async -> Int32 {
        for await event in events {
            if case .exited(let status) = event { return status }
        }
        return -1
    }

    /// Stops the process and its children (yt-dlp may be running ffmpeg).
    /// `events` still ends with `.exited`, so callers can wait for that.
    func terminate() {
        send(SIGTERM)
        DispatchQueue.global().asyncAfter(deadline: .now() + 3) { self.send(SIGKILL) }
    }

    private func send(_ signal: Int32) {
        // Once everything has finished, the ID could belong to another process.
        guard !completion.isFinished else { return }
        // Foundation starts each child in its own process group, so signalling
        // the group reaches ffmpeg too. Fall back to the process alone.
        if killpg(processID, signal) != 0 {
            kill(processID, signal)
        }
    }

    private static func readLines(
        from handle: FileHandle,
        completion: Completion,
        onLine: @escaping @Sendable (String) -> Void
    ) {
        let buffer = OSAllocatedUnfairLock(initialState: LineBuffer())
        handle.readabilityHandler = { handle in
            let data = handle.availableData
            if data.isEmpty {
                handle.readabilityHandler = nil
                if let rest = buffer.withLock({ $0.flush() }) { onLine(rest) }
                completion.pipeClosed()
            } else {
                buffer.withLock { $0.append(data) }.forEach(onLine)
            }
        }
    }
}

/// Finishes the stream once the process has exited *and* both pipes are drained,
/// so the last error lines are never lost.
private final class Completion: Sendable {
    private struct State {
        var pending = 3
        var status: Int32 = -1
    }

    private let state = OSAllocatedUnfairLock(initialState: State())
    private let continuation: AsyncStream<ProcessEvent>.Continuation

    init(continuation: AsyncStream<ProcessEvent>.Continuation) {
        self.continuation = continuation
    }

    var isFinished: Bool { state.withLock { $0.pending == 0 } }

    func pipeClosed() { complete(status: nil) }
    func processExited(status: Int32) { complete(status: status) }

    private func complete(status: Int32?) {
        let finalStatus: Int32? = state.withLock { state in
            if let status { state.status = status }
            state.pending -= 1
            return state.pending == 0 ? state.status : nil
        }
        if let finalStatus {
            continuation.yield(.exited(finalStatus))
            continuation.finish()
        }
    }
}
