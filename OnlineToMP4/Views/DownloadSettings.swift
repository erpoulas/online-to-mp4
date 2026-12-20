import SwiftUI

/// The form's remembered choices, shared by the views that need them.
struct DownloadSettings: DynamicProperty {
    @AppStorage("quality") var quality = Quality.best
    @AppStorage("useBrowserCookies") var useCookies = false
    @AppStorage("cookiesBrowser") var browser = Browser.chrome
    @AppStorage("outputDirectory") var outputPath = URL.downloadsDirectory.path(percentEncoded: false)

    var options: DownloadOptions {
        DownloadOptions(
            quality: quality,
            outputDirectory: URL(filePath: outputPath, directoryHint: .isDirectory),
            cookiesBrowser: useCookies ? browser : nil
        )
    }
}
