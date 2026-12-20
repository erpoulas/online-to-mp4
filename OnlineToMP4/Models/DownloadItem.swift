import Foundation
import Observation

struct DownloadProgress: Equatable, Sendable {
    /// 0...1, or `nil` when the site doesn't report a size.
    var fraction: Double?
    var speed: String?
    var eta: String?
}

enum DownloadStatus: Equatable, Sendable {
    case queued
    case downloading
    case merging
    case done
    case failed(message: String)
    case cancelled

    var isActive: Bool {
        switch self {
        case .queued, .downloading, .merging: true
        case .done, .failed, .cancelled: false
        }
    }
}

@MainActor
@Observable
final class DownloadItem: Identifiable {
    nonisolated let id = UUID()
    let url: String
    var options: DownloadOptions

    var title: String?
    var status: DownloadStatus = .queued
    var progress = DownloadProgress()
    var outputFile: URL?

    /// Video and audio usually arrive as two files, each going from 0 to 100%.
    var currentPart = 0
    var totalParts = 1

    /// Files yt-dlp said it was writing. Used to clean up after a cancel.
    @ObservationIgnored var destinations: [URL] = []
    @ObservationIgnored var process: RunningProcess?
    @ObservationIgnored var titleTask: Task<Void, Never>?

    init(url: String, options: DownloadOptions) {
        self.url = url
        self.options = options
    }

    var displayTitle: String { title ?? url }

    var statusLabel: String {
        switch status {
        case .queued: "Queued"
        case .downloading: "Downloading"
        case .merging: options.quality == .audio ? "Converting" : "Merging"
        case .done: "Done"
        case .failed: "Failed"
        case .cancelled: "Cancelled"
        }
    }

    func resetForRetry(options: DownloadOptions) {
        self.options = options
        status = .queued
        progress = DownloadProgress()
        outputFile = nil
        currentPart = 0
        totalParts = 1
        destinations = []
    }
}
