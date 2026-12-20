import SwiftUI

struct LogView: View {
    let log: LogStore
    @AppStorage("showsLog") private var isExpanded = false

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Button {
                    isExpanded.toggle()
                } label: {
                    Label("Log", systemImage: isExpanded ? "chevron.down" : "chevron.right")
                        .contentShape(.rect)
                }
                .buttonStyle(.plain)
                Spacer()
                if isExpanded {
                    Button("Copy") {
                        NSPasteboard.general.clearContents()
                        NSPasteboard.general.setString(log.text, forType: .string)
                    }
                    Button("Clear", action: log.clear)
                }
            }
            .controlSize(.small)
            if isExpanded { output }
        }
        .padding(.horizontal)
        .padding(.vertical, 8)
    }

    private var output: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 2) {
                ForEach(log.lines) { line in
                    Text(line.text)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .font(.caption.monospaced())
            .textSelection(.enabled)
            .padding(8)
        }
        .defaultScrollAnchor(.bottom)
        .frame(height: 160)
        .background(.background.secondary, in: .rect(cornerRadius: 6))
    }
}
