import SwiftUI

@main
struct MicGainApp: App {
    @StateObject private var model = Model()

    var body: some Scene {
        MenuBarExtra {
            ContentView(model: model)
        } label: {
            Image(systemName: model.running ? "mic.fill" : "mic.slash")
        }
        .menuBarExtraStyle(.window)
    }
}
