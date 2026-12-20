import SwiftUI

struct DownloadRowView: View {
    @Environment(DownloadManager.self) private var manager
    private let settings = DownloadSettings()
    let item: DownloadItem

    init(item: DownloadItem) { self.item = item }

    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 5) {
                Text(item.displayTitle)
                    .fontWeight(.medium)
                    .lineLimit(1)
                    .truncationMode(.middle)
                    .help(item.displayTitle)
                progressBar
                detail
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            actionButton
        }
        .padding(.vertical, 6)
    }

    @ViewBuilder private var progressBar: some View {
        switch item.status {
        case .downloading:
            // Indeterminate until yt-dlp reports a percentage.
            ProgressView(value: item.progress.fraction)
                .progressViewStyle(.linear)
        case .merging:
            ProgressView().progressViewStyle(.linear)
        case .queued:
            ProgressView(value: 0.0)
        case .done, .failed, .cancelled:
            EmptyView()
        }
    }

    private var detail: some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            Label(item.statusLabel, systemImage: icon)
                .foregroundStyle(tint)
                .fixedSize()
            if case .failed(let message) = item.status {
                Text(message)
                    .foregroundStyle(.primary)
                    .fixedSize(horizontal: false, vertical: true)
                    .textSelection(.enabled)
            }
            if item.status == .queued, item.title == nil {
                Text("Fetching title…")
            }
            if item.status == .downloading {
                if item.totalParts > 1, item.currentPart > 0 {
                    Text("File \(item.currentPart) of \(item.totalParts)")
                        .help("Video and audio are downloaded separately, then merged.")
                }
                if let fraction = item.progress.fraction {
                    Text(fraction, format: .percent.precision(.fractionLength(0)))
                }
                if let speed = item.progress.speed { Text(speed) }
                if let eta = item.progress.eta { Text("ETA \(eta)") }
            }
        }
        .font(.callout)
        .monospacedDigit()
        .foregroundStyle(.secondary)
    }

    @ViewBuilder private var actionButton: some View {
        switch item.status {
        case .queued, .downloading, .merging:
            Button("Cancel") { manager.cancel(item) }
        case .done:
            Button("Show in Finder", action: showInFinder)
        case .failed, .cancelled:
            Button("Retry") { manager.retry(item, options: settings.options) }
                .help("Try again with the quality, folder and cookies selected above.")
        }
    }

    private var icon: String {
        switch item.status {
        case .queued: "clock"
        case .downloading: "arrow.down.circle"
        case .merging: "gearshape.2"
        case .done: "checkmark.circle.fill"
        case .failed: "exclamationmark.triangle.fill"
        case .cancelled: "xmark.circle"
        }
    }

    private var tint: Color {
        switch item.status {
        case .done: .green
        case .failed: .red
        case .downloading, .merging: .accentColor
        case .queued, .cancelled: .secondary
        }
    }

    private func showInFinder() {
        if let file = item.outputFile, FileManager.default.fileExists(atPath: file.path(percentEncoded: false)) {
            NSWorkspace.shared.activateFileViewerSelecting([file])
        } else {
            NSWorkspace.shared.open(item.options.outputDirectory)
        }
    }
}
