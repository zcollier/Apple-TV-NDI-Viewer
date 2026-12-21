import SwiftUI

@main
struct CameraControlApp: App {
    @State private var browser = DeviceBrowser()
    #if os(macOS)
    @State private var preview = CameraPreview()
    #endif
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        #if os(macOS)
        Window("VRHS Auditorium Monitors", id: "main") {
            ContentView()
                .environment(browser)
                .environment(preview)
                .onAppear { browser.start() }
        }
        .defaultSize(width: 760, height: 520)
        .commands {
            CommandGroup(replacing: .help) {
                HelpMenuButton()
            }
            LivePreviewCommands()
        }

        Window("Camera Preview", id: CameraPreview.windowID) {
            PreviewWindow()
                .environment(browser)
                .environment(preview)
        }
        .defaultSize(width: 960, height: 600)

        Window("VRHS Auditorium Monitors Help", id: "help") {
            HelpWindow()
        }
        .defaultSize(width: 860, height: 620)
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
