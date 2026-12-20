import Foundation
import Observation

struct LogLine: Identifiable, Sendable {
    let id: Int
    let text: String
}

/// Raw process output for the Log panel.
@MainActor
@Observable
final class LogStore {
    private(set) var lines: [LogLine] = []
    @ObservationIgnored private var nextID = 0
    private let limit = 3000

    var text: String { lines.map(\.text).joined(separator: "\n") }

    func append(_ text: String) {
        // Consecutive progress lines overwrite each other, like in a terminal.
        let prefix = YtDlpOutputParser.progressPrefix
        if text.hasPrefix(prefix), let last = lines.last, last.text.hasPrefix(prefix) {
            lines.removeLast()
        }
        lines.append(LogLine(id: nextID, text: text))
        nextID += 1
        if lines.count > limit { lines.removeFirst(limit / 10) }
    }

    func clear() { lines = [] }
}
