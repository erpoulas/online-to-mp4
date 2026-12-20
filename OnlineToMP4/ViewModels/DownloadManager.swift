import Foundation
import Observation

/// Owns the queue and every yt-dlp process. One download runs at a time.
@MainActor
@Observable
final class DownloadManager {
    private(set) var items: [DownloadItem] = []
    let log = LogStore()

    @ObservationIgnored private var currentItem: DownloadItem?
    @ObservationIgnored private var askedForNotifications = false

    var hasActiveDownloads: Bool { items.contains { $0.status.isActive } }
    var hasFinishedItems: Bool { items.contains { !$0.status.isActive } }

    // MARK: - Queue

    func add(url: String, options: DownloadOptions) {
        let item = DownloadItem(url: url, options: options)
        items.append(item)
        start(item)
    }

    func retry(_ item: DownloadItem, options: DownloadOptions) {
        // A cancelled process may still be shutting down.
        guard !item.status.isActive, item.process == nil, item !== currentItem else { return }
        item.resetForRetry(options: options)
        start(item)
    }

    func cancel(_ item: DownloadItem) {
        guard item.status.isActive else { return }
        item.status = .cancelled
        // `run` and `fetchTitle` notice the exit and clean up.
        item.process?.terminate()
    }

    func clearFinished() {
        items.removeAll { !$0.status.isActive }
    }

    /// Cancels everything and waits for processes and leftover files to be gone.
    func shutDown() async {
        let pending = items.filter { $0.status.isActive }
        pending.forEach(cancel)
        while currentItem != nil || pending.contains(where: { $0.process != nil }) {
            try? await Task.sleep(for: .milliseconds(50))
        }
    }

    private func start(_ item: DownloadItem) {
        if !askedForNotifications {
            askedForNotifications = true
            Task { await NotificationService.shared.requestPermission() }
        }
        // Titles load right away, even while another download is running.
        item.titleTask = Task { await fetchTitle(for: item) }
        startNextIfIdle()
    }

    private func startNextIfIdle() {
        guard currentItem == nil, let next = items.first(where: { $0.status == .queued }) else { return }
        currentItem = next
        Task {
            await run(next)
            currentItem = nil
            startNextIfIdle()
        }
    }

    // MARK: - yt-dlp

    private func fetchTitle(for item: DownloadItem) async {
        guard item.title == nil else { return }
        let arguments = YtDlpCommand.title(url: item.url, cookiesBrowser: item.options.cookiesBrowser)
        var title: String?
        let result = await runYtDlp(arguments, for: item) { line in
            if title == nil { title = line }
        }
        guard item.status == .queued else { return }
        if result.succeeded, let title {
            item.title = title
        } else {
            fail(item, rawError: result.error)
        }
    }

    private func run(_ item: DownloadItem) async {
        await item.titleTask?.value
        item.titleTask = nil
        guard item.status == .queued else { return }

        let startedAt = Date()
        item.status = .downloading

        let pathReport = FileManager.default.temporaryDirectory
            .appending(path: "OnlineToMP4-\(UUID().uuidString).txt")
        defer { try? FileManager.default.removeItem(at: pathReport) }

        let arguments = YtDlpCommand.download(
            url: item.url,
            title: item.title,
            options: item.options,
            ffmpegDirectory: Toolchain.directory,
            pathReport: pathReport
        )
        let result = await runYtDlp(arguments, for: item) { line in
            handle(line, for: item)
        }

        if item.status == .cancelled {
            LeftoverCleaner.removeLeftovers(of: item.destinations, startedAt: startedAt)
        } else if result.succeeded {
            item.outputFile = reportedFile(at: pathReport) ?? item.destinations.last
            item.status = .done
            await NotificationService.shared.downloadFinished(title: item.displayTitle)
        } else {
            // .part files are kept on failure so Retry can resume.
            fail(item, rawError: result.error)
        }
    }

    private struct RunResult {
        var succeeded = false
        var error: String?
    }

    /// Runs yt-dlp to completion, logging everything and passing stdout on.
    private func runYtDlp(
        _ arguments: [String],
        for item: DownloadItem,
        onOutput: (String) -> Void
    ) async -> RunResult {
        log.append("$ yt-dlp " + arguments.joined(separator: " "))

        let process: RunningProcess
        do {
            process = try RunningProcess(
                executable: Toolchain.ytDlp, arguments: arguments, environment: Toolchain.childEnvironment
            )
        } catch {
            log.append(error.localizedDescription)
            return RunResult(error: "ERROR: Couldn't start yt-dlp. Quit and reopen the app to set it up again.")
        }
        item.process = process
        defer { item.process = nil }

        var result = RunResult()
        for await event in process.events {
            switch event {
            case .stdout(let line):
                log.append(line)
                onOutput(line)
            case .stderr(let line):
                log.append(line)
                if case .error(let message)? = YtDlpOutputParser.parse(line) { result.error = message }
            case .exited(let status):
                log.append("[exit code \(status)]")
                result.succeeded = status == 0
            }
        }
        return result
    }

    private func handle(_ line: String, for item: DownloadItem) {
        guard let event = YtDlpOutputParser.parse(line) else { return }
        switch event {
        case .progress(let progress):
            item.progress = progress
        case .partCount(let count):
            item.totalParts = count
            item.currentPart = 0
        case .downloadDestination(let path):
            item.destinations.append(URL(filePath: path))
            item.currentPart += 1
            item.progress = DownloadProgress()
        case .merging(let output):
            if let output { item.destinations.append(URL(filePath: output)) }
            markMerging(item)
        case .convertingAudio(let output):
            item.destinations.append(URL(filePath: output))
            markMerging(item)
        case .error:
            break
        }
    }

    private func markMerging(_ item: DownloadItem) {
        // Output can still arrive after a cancel; don't let it revive the item.
        if item.status == .downloading { item.status = .merging }
    }

    private func fail(_ item: DownloadItem, rawError: String?) {
        item.status = .failed(message: YtDlpErrorMessage.friendly(
            from: rawError, cookiesBrowser: item.options.cookiesBrowser
        ))
    }

    private func reportedFile(at report: URL) -> URL? {
        guard let text = try? String(contentsOf: report, encoding: .utf8),
              let path = text.split(separator: "\n").last
        else { return nil }
        return URL(filePath: String(path))
    }
}
