import Foundation

enum YtDlpEvent: Equatable, Sendable {
    case progress(DownloadProgress)
    /// How many separate files (video + audio) will be downloaded.
    case partCount(Int)
    case downloadDestination(String)
    case merging(output: String?)
    case convertingAudio(output: String)
    case error(String)
}

enum YtDlpOutputParser {
    static let progressPrefix = "PROGRESS|"

    static func parse(_ line: String) -> YtDlpEvent? {
        if let fields = line.dropping(prefix: progressPrefix) {
            return parseProgress(fields)
        }
        if let path = line.dropping(prefix: "[download] Destination: ") {
            return .downloadDestination(path)
        }
        if line.hasPrefix("[Merger]") {
            // [Merger] Merging formats into "/path/Title.mp4"
            let path = line.dropping(prefix: "[Merger] Merging formats into \"")
            return .merging(output: path.map { String($0.dropLast()) })
        }
        if let path = line.dropping(prefix: "[ExtractAudio] Destination: ") {
            return .convertingAudio(output: path)
        }
        if line.hasPrefix("[info]"), let marker = line.range(of: "format(s): ") {
            // [info] abc123: Downloading 1 format(s): 137+140
            return .partCount(line[marker.upperBound...].split(separator: "+").count)
        }
        if line.hasPrefix("ERROR:") {
            return .error(line)
        }
        return nil
    }

    private static func parseProgress(_ text: String) -> YtDlpEvent? {
        let fields = text.split(separator: "|", omittingEmptySubsequences: false)
            .map { $0.trimmingCharacters(in: .whitespaces) }
        guard fields.count == 3 else { return nil }
        let percent = Double(fields[0].replacingOccurrences(of: "%", with: ""))
        return .progress(DownloadProgress(
            fraction: percent.map { min(max($0 / 100, 0), 1) },
            speed: known(fields[1]),
            eta: known(fields[2])
        ))
    }

    /// yt-dlp prints "NA" or "Unknown" when it has no value.
    private static func known(_ value: String) -> String? {
        value.isEmpty || value == "NA" || value.hasPrefix("Unknown") ? nil : value
    }
}

private extension String {
    func dropping(prefix: String) -> String? {
        hasPrefix(prefix) ? String(dropFirst(prefix.count)) : nil
    }
}
