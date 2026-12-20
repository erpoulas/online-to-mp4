import SwiftUI

struct ContentView: View {
    @Environment(ToolManager.self) private var tools

    var body: some View {
        @Bindable var tools = tools
        Group {
            if tools.isReady {
                MainView()
            } else {
                SetupView()
            }
        }
        .frame(minWidth: 560, minHeight: 440)
        .sheet(isPresented: $tools.showsUpdateSheet) { UpdateView() }
    }
}
