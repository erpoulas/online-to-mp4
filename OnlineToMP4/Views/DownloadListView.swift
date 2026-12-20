import SwiftUI

struct DownloadListView: View {
    @Environment(DownloadManager.self) private var manager

    var body: some View {
        if manager.items.isEmpty {
            ContentUnavailableView(
                "No downloads yet",
                systemImage: "arrow.down.circle",
                description: Text("Paste a link above, or drag one onto this window.")
            )
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            List(manager.items) { DownloadRowView(item: $0) }
            if manager.hasFinishedItems {
                Button("Clear Finished", action: manager.clearFinished)
                    .controlSize(.small)
                    .padding(8)
            }
        }
    }
}
