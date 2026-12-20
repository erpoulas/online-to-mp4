import CryptoKit
import Foundation

enum ToolInstallError: LocalizedError {
    case badResponse(String)
    case checksumMismatch(String)
    case unpackFailed(String)

    var errorDescription: String? {
        switch self {
        case .badResponse(let name):
            "The server didn't return \(name) as expected. Try again later."
        case .checksumMismatch(let name):
            "The downloaded copy of \(name) didn't pass its safety check, so it was discarded. Try again."
        case .unpackFailed(let name):
            "Couldn't unpack \(name). Check that there is enough free disk space."
        }
    }
}

/// Downloads a tool, checks it against its SHA-256 checksum, and only then installs it.
enum ToolInstaller {
    enum Outcome: Sendable { case installed, alreadyCurrent }

    static func isInstalled(_ tool: HelperTool) -> Bool {
        FileManager.default.isExecutableFile(atPath: location(of: tool).path(percentEncoded: false))
    }

    static func install(
        _ tool: HelperTool,
        onProgress: @escaping @Sendable (Double) -> Void
    ) async throws -> Outcome {
        let expected = try await expectedChecksum(for: tool)
        // The receipt records which download is installed, so updates can skip unchanged tools.
        let receipt = Toolchain.directory.appending(path: "\(tool.name).sha256")
        if isInstalled(tool), (try? String(contentsOf: receipt, encoding: .utf8)) == expected {
            return .alreadyCurrent
        }

        let fileManager = FileManager.default
        try fileManager.createDirectory(at: Toolchain.directory, withIntermediateDirectories: true)
        // Staged on the same disk so the final move is instant.
        let staging = Toolchain.directory.appending(path: ".staging-\(UUID().uuidString)", directoryHint: .isDirectory)
        try fileManager.createDirectory(at: staging, withIntermediateDirectories: true)
        defer { try? fileManager.removeItem(at: staging) }

        let download = staging.appending(path: "download")
        try await fetch(tool, to: download, onProgress: onProgress)
        guard try sha256(of: download) == expected else { throw ToolInstallError.checksumMismatch(tool.name) }

        let binary = tool.isZipped ? try await unzip(download, tool: tool, in: staging) : download
        try fileManager.setAttributes([.posixPermissions: 0o755], ofItemAtPath: binary.path(percentEncoded: false))

        let destination = location(of: tool)
        try? fileManager.removeItem(at: receipt)
        try? fileManager.removeItem(at: destination)
        try fileManager.moveItem(at: binary, to: destination)
        try expected.write(to: receipt, atomically: true, encoding: .utf8)
        return .installed
    }

    private static func location(of tool: HelperTool) -> URL {
        Toolchain.directory.appending(path: tool.name, directoryHint: .notDirectory)
    }

    // MARK: - Download

    private static func request(_ address: String, tool: HelperTool) throws -> URLRequest {
        guard let url = URL(string: address) else { throw ToolInstallError.badResponse(tool.name) }
        // "Latest" links must not be answered from a cache.
        return URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData)
    }

    private static func fetch(
        _ tool: HelperTool, to destination: URL, onProgress: @escaping @Sendable (Double) -> Void
    ) async throws {
        let (file, response) = try await URLSession.shared.download(
            for: request(tool.url, tool: tool), delegate: ProgressObserver(onProgress: onProgress)
        )
        guard (response as? HTTPURLResponse)?.statusCode == 200 else {
            try? FileManager.default.removeItem(at: file)
            throw ToolInstallError.badResponse(tool.name)
        }
        try FileManager.default.moveItem(at: file, to: destination)
    }

    // MARK: - Checksum

    private static func expectedChecksum(for tool: HelperTool) async throws -> String {
        switch tool.checksum {
        case .fixed(let value):
            return value
        case .published(let address):
            let (data, response) = try await URLSession.shared.data(for: request(address, tool: tool))
            let fileName = tool.url.split(separator: "/").last.map(String.init) ?? tool.name
            guard (response as? HTTPURLResponse)?.statusCode == 200,
                  let value = checksum(for: fileName, in: String(decoding: data, as: UTF8.self))
            else { throw ToolInstallError.badResponse(tool.name) }
            return value
        }
    }

    static func checksum(for fileName: String, in list: String) -> String? {
        for line in list.split(whereSeparator: \.isNewline) {
            let fields = line.split(separator: " ")
            if fields.count == 2, fields[1] == fileName || fields[1] == "*" + fileName, fields[0].count == 64 {
                return fields[0].lowercased()
            }
        }
        return nil
    }

    private static func sha256(of file: URL) throws -> String {
        let handle = try FileHandle(forReadingFrom: file)
        defer { try? handle.close() }
        var hasher = SHA256()
        while let chunk = try handle.read(upToCount: 1 << 20), !chunk.isEmpty {
            hasher.update(data: chunk)
        }
        return hasher.finalize().map { String(format: "%02x", $0) }.joined()
    }

    // MARK: - Unpack

    private static func unzip(_ archive: URL, tool: HelperTool, in staging: URL) async throws -> URL {
        let folder = staging.appending(path: "unpacked", directoryHint: .isDirectory)
        let process = try RunningProcess(
            executable: URL(filePath: "/usr/bin/ditto"),
            arguments: ["-x", "-k", archive.path(percentEncoded: false), folder.path(percentEncoded: false)],
            environment: Toolchain.childEnvironment
        )
        let binary = folder.appending(path: tool.name, directoryHint: .notDirectory)
        guard await process.waitForExit() == 0,
              FileManager.default.fileExists(atPath: binary.path(percentEncoded: false))
        else { throw ToolInstallError.unpackFailed(tool.name) }
        return binary
    }
}

/// Reports download progress for the async URLSession API.
private final class ProgressObserver: NSObject, URLSessionTaskDelegate, @unchecked Sendable {
    private let onProgress: @Sendable (Double) -> Void
    // Written once, before the task starts.
    private var observation: NSKeyValueObservation?

    init(onProgress: @escaping @Sendable (Double) -> Void) {
        self.onProgress = onProgress
    }

    func urlSession(_ session: URLSession, didCreateTask task: URLSessionTask) {
        observation = task.progress.observe(\.fractionCompleted) { [onProgress] progress, _ in
            onProgress(progress.fractionCompleted)
        }
    }
}
