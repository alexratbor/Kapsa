import SwiftUI
import AppKit

@main
struct KapsaApp: App {
    init() {
        _ = AppLogger.shared
    }
    
    var body: some Scene {
        Window("Kapsa", id: "main") {
            MainView()
                .frame(width: 660, height: 570)
        }
        .windowStyle(.titleBar)
        .windowToolbarStyle(.unifiedCompact)
        .windowResizability(.contentSize)
    }
}
