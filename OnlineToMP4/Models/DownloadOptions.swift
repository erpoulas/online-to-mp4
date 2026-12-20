import Foundation

enum Quality: String, CaseIterable, Identifiable, Sendable {
    case best, p1080, p720, p480, audio

    var id: Self { self }

    var label: String {
        switch self {
        case .best: "Best"
        case .p1080: "1080p"
        case .p720: "720p"
        case .p480: "480p"
        case .audio: "Audio only (MP3)"
        }
    }
}

enum Browser: String, CaseIterable, Identifiable, Sendable {
    case chrome, safari, firefox, edge

    var id: Self { self }
    var label: String { rawValue.capitalized }
}

/// A snapshot of the form, so changing a setting never affects items already queued.
struct DownloadOptions: Sendable {
    var quality: Quality
    var outputDirectory: URL
    /// `nil` when "Use browser cookies" is off.
    var cookiesBrowser: Browser?
}
