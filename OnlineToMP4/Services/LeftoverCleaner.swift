import Foundation

enum LeftoverCleaner {
    /// Removes what a cancelled download left behind.
    /// - Parameters:
    ///   - destinations: files yt-dlp announced it was writing.
    ///   - startedAt: finished pieces are only removed if created after this,
    ///     so a file the user already had is never touched.
    static func removeLeftovers(of destinations: [URL], startedAt: Date) {
        let fileManager = FileManager.default
        for destination in destinations {
            let directory = destination.deletingLastPathComponent()
            let name = destination.lastPathComponent
            // ffmpeg merges into "Title.temp.mp4" before renaming it.
            let tempName = destination.deletingPathExtension().lastPathComponent
                + ".temp." + destination.pathExtension

            let files = (try? fileManager.contentsOfDirectory(
                at: directory, includingPropertiesForKeys: [.creationDateKey]
            )) ?? []
            for file in files {
                let candidate = file.lastPathComponent
                let isPartial = candidate == name + ".part"
                    || candidate.hasPrefix(name + ".part-Frag")
                    || candidate == name + ".ytdl"
                let isOwnPiece = (candidate == name || candidate == tempName)
                    && wasCreated(file, after: startedAt)
                if isPartial || isOwnPiece {
                    try? fileManager.removeItem(at: file)
                }
            }
        }
    }

    private static func wasCreated(_ file: URL, after date: Date) -> Bool {
        guard let created = try? file.resourceValues(forKeys: [.creationDateKey]).creationDate else { return false }
        return created >= date
    }
}
