import Foundation

/// A command-line tool the app downloads for itself.
struct HelperTool: Sendable {
    enum Checksum: Sendable {
        /// Built into the app, for a version that never changes.
        case fixed(String)
        /// Published next to the latest release, as "<sha256>  <file name>" lines.
        case published(String)
    }

    let name: String
    let url: String
    let checksum: Checksum
    var isZipped = false
    /// Rough download size, used to weight the overall progress bar.
    let megabytes: Double

    static let all = [ytDlp, deno, ffmpeg, ffprobe]

    /// yt-dlp and deno follow the latest release because video sites change often.
    static let ytDlp = HelperTool(
        name: "yt-dlp",
        url: "https://github.com/yt-dlp/yt-dlp/releases/latest/download/yt-dlp_macos",
        checksum: .published("https://github.com/yt-dlp/yt-dlp/releases/latest/download/SHA2-256SUMS"),
        megabytes: 38
    )

    #if arch(arm64)
    static let deno = latestDeno(architecture: "aarch64")
    static let ffmpeg = ffmpegTool(
        "ffmpeg", architecture: "arm64", megabytes: 46,
        sha256: "a90e3db6a3fd35f6074b013f948b1aa45b31c6375489d39e572bea3f18336584"
    )
    static let ffprobe = ffmpegTool(
        "ffprobe", architecture: "arm64", megabytes: 46,
        sha256: "bb2db6f5d8cef919da12fbf592119a987202a8c060a886f3cab091f9cab90b64"
    )
    #else
    static let deno = latestDeno(architecture: "x86_64")
    static let ffmpeg = ffmpegTool(
        "ffmpeg", architecture: "x64", megabytes: 79,
        sha256: "ebdddc936f61e14049a2d4b549a412b8a40deeff6540e58a9f2a2da9e6b18894"
    )
    static let ffprobe = ffmpegTool(
        "ffprobe", architecture: "x64", megabytes: 79,
        sha256: "fa3add0ce901f7241abe0dfc0155d958fc834aca3f8ce61f87cc712ae669c1e0"
    )
    #endif

    private static func latestDeno(architecture: String) -> HelperTool {
        let url = "https://github.com/denoland/deno/releases/latest/download/deno-\(architecture)-apple-darwin.zip"
        return HelperTool(
            name: "deno", url: url, checksum: .published(url + ".sha256sum"), isZipped: true, megabytes: 40
        )
    }

    private static func ffmpegTool(
        _ name: String, architecture: String, megabytes: Double, sha256: String
    ) -> HelperTool {
        HelperTool(
            name: name,
            url: "https://github.com/eugeneware/ffmpeg-static/releases/download/b6.1.1/\(name)-darwin-\(architecture)",
            checksum: .fixed(sha256),
            megabytes: megabytes
        )
    }
}
