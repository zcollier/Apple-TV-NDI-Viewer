import AVFoundation
import SwiftUI

@main
struct NDIViewerApp: App {
    @State private var discovery = NDIDiscovery()

    init() {
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.playback, mode: .moviePlayback)
        try? session.setActive(true)
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(discovery)
                .onAppear { discovery.start() }
        }
    }
}

/// Keys for values saved in UserDefaults.
enum SettingsKey {
    static let audioEnabled = "audioEnabled"
}

struct RootView: View {
    var body: some View {
        TabView {
            SourceListView()
                .tabItem { Label("Sources", systemImage: "antenna.radiowaves.left.and.right") }
            SettingsView()
                .tabItem { Label("Settings", systemImage: "gearshape") }
        }
    }
}
