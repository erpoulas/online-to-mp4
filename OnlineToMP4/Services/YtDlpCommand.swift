import Foundation

/// Builds yt-dlp argument arrays. Nothing here ever goes through a shell.
enum YtDlpCommand {
    static func title(url: String, cookiesBrowser: Browser?) -> [String] {
        ["--get-title", "--no-playlist"] + cookies(cookiesBrowser) + ["--", url]
    }

    /// - Parameter pathReport: yt-dlp writes the final file's path here, which is
    ///   more reliable than guessing it from the log.
    static func download(
        url: String,
        title: String?,
        options: DownloadOptions,
        ffmpegDirectory: URL,
        pathReport: URL
    ) -> [String] {
        var arguments = formatArguments(options.quality)
        arguments += [
            "--newline",
            "--no-playlist",
            "--progress-template",
            "download:\(YtDlpOutputParser.progressPrefix)%(progress._percent_str)s|%(progress._speed_str)s|%(progress._eta_str)s",
            "--ffmpeg-location", ffmpegDirectory.path(percentEncoded: false),
            "--print-to-file", "after_move:filepath", escapeTemplate(pathReport.path(percentEncoded: false)),
            "-o", outputTemplate(directory: options.outputDirectory, title: title),
        ]
        arguments += cookies(options.cookiesBrowser)
        // "--" stops a URL from ever being read as an option.
        arguments += ["--", url]
        return arguments
    }

    private static func formatArguments(_ quality: Quality) -> [String] {
        switch quality {
        case .best: video("bv*+ba/b")
        case .p1080: video("bv*[height<=1080]+ba/b[height<=1080]")
        case .p720: video("bv*[height<=720]+ba/b[height<=720]")
        case .p480: video("bv*[height<=480]+ba/b[height<=480]")
        case .audio: ["-x", "--audio-format", "mp3"]
        }
    }

    private static func video(_ format: String) -> [String] {
        // Resolution still comes first. Among equals, prefer H.264/AAC, because
        // QuickTime can't play every format that fits inside an MP4.
        ["-f", format, "-S", "res,fps,codec:h264:m4a", "--merge-output-format", "mp4"]
    }

    private static func cookies(_ browser: Browser?) -> [String] {
        guard let browser else { return [] }
        return ["--cookies-from-browser", browser.rawValue]
    }

    private static func outputTemplate(directory: URL, title: String?) -> String {
        // File names have a length limit, so very long titles (common on social
        // sites) are cut to 200 bytes; all others use the plain template.
        let isLong = (title?.utf8.count ?? 0) > 200
        let name = isLong ? "%(title).200B.%(ext)s" : "%(title)s.%(ext)s"
        var folder = directory.path(percentEncoded: false)
        if !folder.hasSuffix("/") { folder += "/" }
        return escapeTemplate(folder) + name
    }

    /// "%" is special in yt-dlp templates, but legal in folder names.
    private static func escapeTemplate(_ path: String) -> String {
        path.replacingOccurrences(of: "%", with: "%%")
    }
}
