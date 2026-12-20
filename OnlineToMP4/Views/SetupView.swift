import SwiftUI

/// Shown on first launch while the app fetches its helper tools by itself.
struct SetupView: View {
    @Environment(ToolManager.self) private var tools

    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "arrow.down.circle")
                .font(.system(size: 48))
                .foregroundStyle(.tint)
            Text("Getting things ready")
                .font(.title2.bold())
            Text("The app is downloading the tools it needs (under 300 MB). This only happens once, and there's nothing for you to install.")
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)

            switch tools.state {
            case .failed(let message):
                Text(message)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.red)
                Button("Try Again") { Task { await tools.setUp() } }
                    .buttonStyle(.borderedProminent)
                    .keyboardShortcut(.defaultAction)
            case .working(let step):
                ProgressView(value: tools.progress) { Text(step) }
            case .idle, .finished:
                ProgressView()
            }
        }
        .frame(maxWidth: 380)
        .padding(32)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .onAppear {
            // Not `.task`: closing the window shouldn't interrupt the setup.
            Task { await tools.setUp() }
        }
    }
}
