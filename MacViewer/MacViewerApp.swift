import SwiftUI

@main
struct MacViewerApp: App {
    @State private var model = AppModel()

    var body: some Scene {
        Window("VRHS Cameras", id: "main") {
            ViewerWindow()
                .environment(model)
                .environment(model.discovery)
                .environment(model.playback)
                .onAppear { model.start() }
        }
        .defaultSize(width: 1280, height: 760)

        Settings {
            MacSettingsView()
                .environment(model)
        }
    }
}
