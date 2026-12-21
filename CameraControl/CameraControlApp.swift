import SwiftUI

@main
struct CameraControlApp: App {
    @State private var browser = DeviceBrowser()

    var body: some Scene {
        Window("VRHS Auditorium Monitors", id: "main") {
            ContentView()
                .environment(browser)
                .onAppear { browser.start() }
        }
        .defaultSize(width: 760, height: 520)
    }
}
