import SwiftUI

/// The list of cameras. Tapping one plays it full screen.
struct CameraListView: View {
    @Environment(NDIDiscovery.self) private var discovery
    @Environment(PlaybackController.self) private var playback
    @State private var showingSettings = false

    var body: some View {
        NavigationStack {
            Group {
                if !discovery.isAvailable {
                    ContentUnavailableView(
                        "NDI Unavailable",
                        systemImage: "exclamationmark.triangle",
                        description: Text("The NDI library couldn't start on this device."))
                } else if discovery.sources.isEmpty {
                    ContentUnavailableView {
                        Label("Searching for Cameras", systemImage: "antenna.radiowaves.left.and.right")
                    } description: {
                        Text("Make sure your NDI sources are on the same Wi-Fi network as this device.")
                    } actions: {
                        ProgressView()
                    }
                } else {
                    List {
                        Section("Select a Camera") {
                            ForEach(discovery.sources) { source in
                                Button {
                                    playback.play(source)
                                } label: {
                                    CameraRow(source: source)
                                }
                                .foregroundStyle(.primary)
                            }
                        }
                    }
                }
            }
            .navigationTitle("VRHS Auditorium")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        showingSettings = true
                    } label: {
                        Label("Settings", systemImage: "gearshape")
                    }
                }
            }
            .sheet(isPresented: $showingSettings) {
                IOSSettingsView()
            }
        }
        .fullScreenCover(isPresented: Binding(
            get: { playback.currentSource != nil },
            set: { if !$0 { playback.stop() } }
        )) {
            CameraPlayerView()
        }
    }
}

private struct CameraRow: View {
    let source: NDISource

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: "video.fill")
                .foregroundStyle(.tint)
                .frame(width: 28)
            VStack(alignment: .leading, spacing: 2) {
                Text(source.streamName)
                    .font(.headline)
                if !source.machineName.isEmpty {
                    Text(source.machineName)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
            Spacer()
            Image(systemName: "play.circle")
                .font(.title2)
                .foregroundStyle(.tint)
        }
        .padding(.vertical, 6)
        .contentShape(Rectangle())
    }
}
