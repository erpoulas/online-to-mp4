import AppKit

/// Owns the manager so that quitting can stop running processes cleanly.
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    let manager = DownloadManager()

    func applicationDidFinishLaunching(_ notification: Notification) {
        NotificationService.shared.activate()
    }

    /// Closing the window quits, unless downloads are still running.
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        !manager.hasActiveDownloads
    }

    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        guard manager.hasActiveDownloads else { return .terminateNow }

        let alert = NSAlert()
        alert.messageText = "Downloads are still in progress"
        alert.informativeText = "Quitting now cancels them and deletes the partial files."
        alert.addButton(withTitle: "Quit")
        alert.addButton(withTitle: "Keep Downloading")
        guard alert.runModal() == .alertFirstButtonReturn else { return .terminateCancel }

        Task {
            await manager.shutDown()
            sender.reply(toApplicationShouldTerminate: true)
        }
        return .terminateLater
    }
}
