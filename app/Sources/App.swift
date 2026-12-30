import SwiftUI

@main
struct MacDroidApp: App {
    @StateObject private var model = Model(live: true)

    var body: some Scene {
        MenuBarExtra {
            Panel(model: model)
        } label: {
            Image(systemName: model.symbol)
                .accessibilityLabel("MacDroid: \(model.title)")
        }
        .menuBarExtraStyle(.window)
    }
}
