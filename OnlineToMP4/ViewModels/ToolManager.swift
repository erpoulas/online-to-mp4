import Foundation
import Observation

/// Installs and updates the app's own copies of yt-dlp, ffmpeg and deno.
@MainActor
@Observable
final class ToolManager {
    enum State: Equatable {
        case idle
        case working(step: String)
        case finished
        case failed(message: String)

        var isWorking: Bool {
            if case .working = self { true } else { false }
        }
    }

    private(set) var isReady = Toolchain.isInstalled
    private(set) var state = State.idle
    private(set) var progress = 0.0
    private(set) var output = ""
    var showsUpdateSheet = false

    /// First launch: fetch whatever is missing.
    func setUp() async {
        guard !isReady else { return }
        await install(HelperTool.all.filter { !ToolInstaller.isInstalled($0) })
        isReady = Toolchain.isInstalled && state == .finished
    }

    /// Menu command: fetch newer versions, if there are any.
    func update() async {
        guard !state.isWorking else { return }
        showsUpdateSheet = true
        await install([.ytDlp, .deno])
    }

    private func install(_ tools: [HelperTool]) async {
        guard !state.isWorking else { return }
        output = ""
        progress = 0
        let total = tools.reduce(0) { $0 + $1.megabytes }
        var completed = 0.0

        do {
            for tool in tools {
                state = .working(step: "Getting \(tool.name)…")
                let base = completed
                let outcome = try await ToolInstaller.install(tool) { fraction in
                    Task { @MainActor in
                        // Updates can arrive late; never move the bar backwards.
                        self.progress = max(self.progress, (base + fraction * tool.megabytes) / total)
                    }
                }
                completed += tool.megabytes
                progress = max(progress, completed / total)
                switch outcome {
                case .installed: output += "\(tool.name): installed the latest version\n"
                case .alreadyCurrent: output += "\(tool.name): already up to date\n"
                }
            }
            // macOS scans a new program the first time it runs, so do that now
            // instead of making the first download look stuck.
            state = .working(step: "Finishing up…")
            try await checkYtDlp()
            state = .finished
        } catch {
            output += error.localizedDescription + "\n"
            state = .failed(message: error.localizedDescription)
        }
    }

    private struct LaunchError: LocalizedError {
        var errorDescription: String? { "yt-dlp was downloaded but couldn't be started. Try again." }
    }

    private func checkYtDlp() async throws {
        let process = try RunningProcess(
            executable: Toolchain.ytDlp, arguments: ["--version"], environment: Toolchain.childEnvironment
        )
        for await event in process.events {
            switch event {
            case .stdout(let version): output += "yt-dlp version: \(version)\n"
            case .stderr(let line): output += line + "\n"
            case .exited(let status): if status != 0 { throw LaunchError() }
            }
        }
    }
}
