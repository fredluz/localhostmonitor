import AppKit
import SwiftUI

@main
struct LocalhostMonitorApp: App {
    @StateObject private var viewModel = ServerListViewModel()

    init() {
        // Prevent a Dock icon and keep this as a menu bar utility app.
        NSApplication.shared.setActivationPolicy(.accessory)
    }

    var body: some Scene {
        MenuBarExtra("Localhost Monitor", systemImage: "network") {
            MenuContentView(viewModel: viewModel)
        }
        .menuBarExtraStyle(.window)
    }
}
