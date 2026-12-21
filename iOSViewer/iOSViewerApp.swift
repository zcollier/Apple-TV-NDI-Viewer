import AVFoundation
import SwiftUI

@main
struct iOSViewerApp: App {
    @State private var model = AppModel()
    @Environment(\.scenePhase) private var scenePhase

    init() {
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.playback, mode: .moviePlayback)
        try? session.setActive(true)
    }

    var body: some Scene {
        WindowGroup {
            CameraListView()
                .environment(model)
                .environment(model.discovery)
                .environment(model.playback)
                .onAppear { model.start() }
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { model.resume() }
        }
    }
}
