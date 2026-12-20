import SwiftUI

struct DownloadFormView: View {
    @Environment(DownloadManager.self) private var manager
    private let settings = DownloadSettings()

    @State private var urlText = ""
    @State private var showsInvalidLink = false
    @State private var isChoosingFolder = false
    @FocusState private var isURLFocused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            urlRow
            if showsInvalidLink {
                Text("That doesn't look like a link. Paste the full address of a video page.")
                    .font(.callout)
                    .foregroundStyle(.red)
            }
            optionsRow
            folderRow
        }
        .onAppear { isURLFocused = true }
        .fileImporter(isPresented: $isChoosingFolder, allowedContentTypes: [.folder]) { result in
            if case .success(let folder) = result {
                settings.outputPath = folder.path(percentEncoded: false)
            }
        }
        .fileDialogDefaultDirectory(settings.options.outputDirectory)
    }

    private var urlRow: some View {
        HStack {
            TextField("Video URL", text: $urlText, prompt: Text("Paste or drop a video link"))
                .textFieldStyle(.roundedBorder)
                .focused($isURLFocused)
                .onSubmit(download)
                .onChange(of: urlText) { showsInvalidLink = false }
            Button("Paste") {
                if let text = NSPasteboard.general.string(forType: .string) {
                    urlText = text.trimmingCharacters(in: .whitespacesAndNewlines)
                }
            }
            Button("Download", action: download)
                .buttonStyle(.borderedProminent)
                .disabled(urlText.isEmpty)
        }
    }

    private var optionsRow: some View {
        HStack(spacing: 16) {
            Picker("Quality", selection: settings.$quality) {
                ForEach(Quality.allCases) { Text($0.label).tag($0) }
            }
            .fixedSize()
            Spacer()
            Toggle("Use browser cookies", isOn: settings.$useCookies)
                .help("For private or age-restricted videos. Uses the sign-in from your browser.")
            Picker("Browser", selection: settings.$browser) {
                ForEach(Browser.allCases) { Text($0.label).tag($0) }
            }
            .labelsHidden()
            .fixedSize()
            .disabled(!settings.useCookies)
        }
    }

    private var folderRow: some View {
        HStack {
            Text("Save to")
            Text((settings.outputPath as NSString).abbreviatingWithTildeInPath)
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .truncationMode(.middle)
                .help(settings.outputPath)
            Spacer()
            Button("Change…") { isChoosingFolder = true }
        }
    }

    private func download() {
        guard !urlText.isEmpty else { return }
        guard let url = LinkParser.normalize(urlText) else {
            showsInvalidLink = true
            return
        }
        manager.add(url: url, options: settings.options)
        urlText = ""
    }
}
