import SwiftUI

@main
struct OnlineToMP4App: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @State private var tools = ToolManager()

    private var manager: DownloadManager { appDelegate.manager }

    var body: some Scene {
        Window("Online to MP4", id: "main") {
            ContentView()
                .environment(manager)
                .environment(tools)
        }
        .defaultSize(width: 680, height: 560)
        .commands {
            CommandGroup(after: .appInfo) {
                Button("Update yt-dlp") {
                    Task { await tools.update() }
                }
                // Replacing yt-dlp while it runs could break the download.
                .disabled(!tools.isReady || manager.hasActiveDownloads || tools.state.isWorking)
            }
        }
    }
}
