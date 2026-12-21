import SwiftUI

@main
struct CameraControlApp: App {
    @State private var browser = DeviceBrowser()
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        #if os(macOS)
        Window("VRHS Auditorium Monitors", id: "main") {
            ContentView()
                .environment(browser)
                .onAppear { browser.start() }
        }
        .defaultSize(width: 760, height: 520)
        #else
        WindowGroup {
            NavigationStack {
                ContentView()
                    .navigationTitle("Auditorium Monitors")
            }
            .environment(browser)
            .onAppear { browser.start() }
        }
        .onChange(of: scenePhase) { _, phase in
            // iOS drops network connections in the background; reconnect on return.
            if phase == .active { browser.resume() }
        }
        #endif
    }
}
