import AVFoundation
import SwiftUI

@main
struct NDIViewerApp: App {
    @State private var model = AppModel()
    @Environment(\.scenePhase) private var scenePhase

    init() {
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.playback, mode: .moviePlayback)
        try? session.setActive(true)
    }

    var body: some Scene {
        WindowGroup {
            RootView()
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

struct RootView: View {
    @Environment(PlaybackController.self) private var playback

    var body: some View {
        TabView {
            SourceListView()
                .tabItem { Label("Sources", systemImage: "antenna.radiowaves.left.and.right") }
            SettingsView()
                .tabItem { Label("Settings", systemImage: "gearshape") }
        }
        .fullScreenCover(isPresented: Binding(
            get: { playback.currentSource != nil },
            set: { if !$0 { playback.stop() } }
        )) {
            PlayerView()
        }
    }
}
