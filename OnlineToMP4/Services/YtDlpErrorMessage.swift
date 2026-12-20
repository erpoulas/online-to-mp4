import Foundation

/// Translates yt-dlp's stderr into something a person can act on.
enum YtDlpErrorMessage {
    static func friendly(from rawError: String?, cookiesBrowser: Browser?) -> String {
        guard let rawError else {
            return "The download stopped unexpectedly. See the log for details."
        }
        let text = rawError.lowercased().replacingOccurrences(of: "’", with: "'")
        func has(_ needles: String...) -> Bool { needles.contains { text.contains($0) } }

        let cookieHint = if let cookiesBrowser {
            "check that you're signed in to the site in \(cookiesBrowser.label)"
        } else {
            "try enabling browser cookies"
        }

        // Cookie problems first: their text can also mention permissions or sign-in.
        if has("cookies.binarycookies") || (cookiesBrowser == .safari && has("operation not permitted")) {
            return "macOS blocked access to Safari's cookies. Give this app Full Disk Access in System Settings → Privacy & Security, or pick another browser."
        }
        if has("cookies database", "failed to decrypt", "could not copy"), has("cookie") {
            let name = cookiesBrowser?.label ?? "the browser"
            return "Couldn't read cookies from \(name). Make sure it's installed and you've used it to visit the site."
        }
        if has("confirm you're not a bot") {
            return "The site wants proof you're not a bot: \(cookieHint)."
        }
        if has("confirm your age", "age-restricted", "age restricted", "inappropriate for some users") {
            return "Video is age-restricted: \(cookieHint)."
        }
        if has("private video", "video is private", "this video is only available to", "access restricted") {
            return "Video is private: \(cookieHint)."
        }
        if has("members-only", "join this channel") {
            return "Video is for members only: \(cookieHint)."
        }
        if has("sign in", "log in", "login required", "logged-in", "registered users", "--cookies") {
            return "This video requires an account: \(cookieHint)."
        }
        if has("drm") {
            return "This video is DRM-protected and can't be downloaded."
        }
        if has("in your country", "geo restrict", "geo-restrict", "from your location") {
            return "This video isn't available in your region."
        }
        if has("unsupported url") {
            return "This site or link isn't supported. Check that it points to a video page."
        }
        if has("requested format is not available") {
            return "This quality isn't available for the video. Try another one, or update yt-dlp."
        }
        if has("no space left") {
            return "The disk is full. Free up some space and try again."
        }
        if has("file name too long") {
            return "The video's title is too long to use as a file name."
        }
        if has("permission denied", "operation not permitted", "read-only file system") {
            return "Can't write to the output folder. Choose another folder and try again."
        }
        if has("nodename nor servname", "failed to resolve", "network is unreachable", "timed out", "connection refused", "connection reset") {
            return "Couldn't reach the site. Check your internet connection and the link."
        }
        if has("http error 429", "too many requests") {
            return "The site is limiting requests. Wait a while and try again."
        }
        if has("http error 403", "forbidden") {
            return "The site refused the download. Update yt-dlp from the app menu, or \(cookieHint)."
        }
        if has("http error 404", "video unavailable", "has been removed", "no longer available", "does not exist") {
            return "Video not found. It may have been removed, or the link is wrong."
        }
        if has("no video", "no media") {
            return "No video was found at this link."
        }
        if has("postprocessing", "ffmpeg", "ffprobe") {
            return "The video was downloaded but ffmpeg couldn't process it. See the log for details."
        }
        if has("unable to extract", "please report this issue") {
            return "yt-dlp couldn't read this page. The site may have changed: try Update yt-dlp in the app menu."
        }
        return summary(of: rawError)
    }

    /// Fallback: the raw error without its "ERROR: [site] id:" prefix and bug-report boilerplate.
    private static func summary(of rawError: String) -> String {
        var text = rawError.replacingOccurrences(
            of: #"^ERROR:\s*(\[[^\]]+\]\s*([\w-]+:\s+)?)?"#, with: "", options: .regularExpression
        )
        if let end = text.range(of: "; please report")?.lowerBound { text = String(text[..<end]) }
        return text.isEmpty ? "The download failed. See the log for details." : String(text.prefix(200))
    }
}
