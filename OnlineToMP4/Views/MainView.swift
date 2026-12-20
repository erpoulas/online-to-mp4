import CoreTransferable
import SwiftUI

struct MainView: View {
    @Environment(DownloadManager.self) private var manager
    private let settings = DownloadSettings()
    @State private var isDropTarget = false

    var body: some View {
        VStack(spacing: 0) {
            DownloadFormView()
                .padding()
            Divider()
            DownloadListView()
            Divider()
            LogView(log: manager.log)
        }
        .dropDestination(for: DroppedLink.self) { links, _ in
            let urls = links.compactMap { LinkParser.normalize($0.text) }
            urls.forEach { manager.add(url: $0, options: settings.options) }
            return !urls.isEmpty
        } isTargeted: {
            isDropTarget = $0
        }
        .overlay {
            if isDropTarget {
                RoundedRectangle(cornerRadius: 8)
                    .strokeBorder(.tint, lineWidth: 3)
                    .padding(2)
                    .allowsHitTesting(false)
            }
        }
    }
}

/// Accepts both links dragged from a browser and dragged text.
private struct DroppedLink: Transferable {
    let text: String

    static var transferRepresentation: some TransferRepresentation {
        ProxyRepresentation(importing: { (url: URL) in DroppedLink(text: url.absoluteString) })
        ProxyRepresentation(importing: { (text: String) in DroppedLink(text: text) })
    }
}
