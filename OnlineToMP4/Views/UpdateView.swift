import SwiftUI

struct UpdateView: View {
    @Environment(ToolManager.self) private var tools

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title).font(.headline)
            if case .working(let step) = tools.state {
                ProgressView(value: tools.progress) { Text(step) }
            }
            ScrollView {
                Text(tools.output)
                    .font(.callout.monospaced())
                    .textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(8)
            }
            .background(.background.secondary, in: .rect(cornerRadius: 6))
            HStack {
                Spacer()
                Button("Close") { tools.showsUpdateSheet = false }
                    .keyboardShortcut(.defaultAction)
                    .disabled(tools.state.isWorking)
            }
        }
        .padding()
        .frame(width: 460, height: 260)
        .interactiveDismissDisabled(tools.state.isWorking)
    }

    private var title: String {
        switch tools.state {
        case .idle, .working: "Updating yt-dlp…"
        case .finished: "yt-dlp is up to date"
        case .failed: "Couldn't update yt-dlp"
        }
    }
}
