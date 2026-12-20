import Foundation

/// Where the app keeps its own copies of the command-line tools.
/// Nothing is installed system-wide; deleting this folder removes them all.
enum Toolchain {
    static var directory: URL {
        URL.applicationSupportDirectory
            .appending(path: "OnlineToMP4/bin", directoryHint: .isDirectory)
    }

    static var ytDlp: URL { directory.appending(path: "yt-dlp", directoryHint: .notDirectory) }

    static var isInstalled: Bool {
        HelperTool.all.allSatisfy(ToolInstaller.isInstalled)
    }

    /// Environment for child processes. PATH lets yt-dlp find deno (needed for
    /// YouTube); the locale keeps non-Latin titles intact.
    static var childEnvironment: [String: String] {
        var environment = ProcessInfo.processInfo.environment
        environment["PATH"] = directory.path(percentEncoded: false) + ":/usr/bin:/bin:/usr/sbin:/sbin"
        environment["LC_ALL"] = "en_US.UTF-8"
        environment["PYTHONIOENCODING"] = "utf-8"
        return environment
    }
}
