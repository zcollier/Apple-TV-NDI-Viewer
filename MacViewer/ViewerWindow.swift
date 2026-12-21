import AppKit
import SwiftUI

/// Cameras in the sidebar, the selected camera in the main area.
struct ViewerWindow: View {
    @Environment(NDIDiscovery.self) private var discovery
    @Environment(PlaybackController.self) private var playback
    @AppStorage(SettingsKey.audioEnabled) private var audioEnabled = true

    @State private var columnVisibility = NavigationSplitViewVisibility.all
    @State private var isFullScreen = false
    @State private var sleepActivity: NSObjectProtocol?

    var body: some View {
        NavigationSplitView(columnVisibility: $columnVisibility) {
            SourceSidebar()
                .navigationSplitViewColumnWidth(min: 220, ideal: 260, max: 360)
        } detail: {
            PlayerPane(toggleFullScreen: toggleFullScreen)
        }
        .navigationTitle("VRHS Auditorium")
        .navigationSubtitle(playback.currentSource?.streamName ?? "Select a Camera")
        .toolbar {
            ToolbarItemGroup {
                Button {
                    audioEnabled.toggle()
                } label: {
                    Label(audioEnabled ? "Mute" : "Unmute",
                          systemImage: audioEnabled ? "speaker.wave.2.fill" : "speaker.slash.fill")
                }
                .help(audioEnabled ? "Turn audio off" : "Turn audio on")

                Button {
                    playback.stop()
                } label: {
                    Label("Stop", systemImage: "stop.fill")
                }
                .help("Stop playing")
                .disabled(playback.currentSource == nil)

                Button(action: toggleFullScreen) {
                    Label(isFullScreen ? "Exit Full Screen" : "Full Screen",
                          systemImage: isFullScreen
                            ? "arrow.down.right.and.arrow.up.left"
                            : "arrow.up.left.and.arrow.down.right")
                }
                .help(isFullScreen ? "Exit full screen (Esc)" : "Full screen (double-click the video)")
            }
        }
        .onChange(of: audioEnabled) { _, enabled in
            playback.session?.setAudioEnabled(enabled)
        }
        .onChange(of: playback.currentSource) { _, source in
            preventDisplaySleep(source != nil)
        }
        .onReceive(NotificationCenter.default.publisher(for: NSWindow.willEnterFullScreenNotification)) { _ in
            isFullScreen = true
            withAnimation { columnVisibility = .detailOnly }
        }
        .onReceive(NotificationCenter.default.publisher(for: NSWindow.willExitFullScreenNotification)) { _ in
            isFullScreen = false
            withAnimation { columnVisibility = .all }
        }
        .onExitCommand {
            if isFullScreen { toggleFullScreen() }
        }
    }

    private func toggleFullScreen() {
        (NSApp.keyWindow ?? NSApp.mainWindow)?.toggleFullScreen(nil)
    }

    /// Keeps the display awake while a camera is showing.
    private func preventDisplaySleep(_ prevent: Bool) {
        if prevent, sleepActivity == nil {
            sleepActivity = ProcessInfo.processInfo.beginActivity(
                options: [.idleDisplaySleepDisabled, .userInitiated],
                reason: "Showing an NDI camera")
        } else if !prevent, let activity = sleepActivity {
            ProcessInfo.processInfo.endActivity(activity)
            sleepActivity = nil
        }
    }
}

private struct SourceSidebar: View {
    @Environment(NDIDiscovery.self) private var discovery
    @Environment(PlaybackController.self) private var playback

    var body: some View {
        Group {
            if !discovery.isAvailable {
                ContentUnavailableView(
                    "NDI Unavailable",
                    systemImage: "exclamationmark.triangle",
                    description: Text("The NDI library couldn't start on this Mac."))
            } else if discovery.sources.isEmpty {
                ContentUnavailableView {
                    Label("Searching for Cameras", systemImage: "antenna.radiowaves.left.and.right")
                } description: {
                    Text("Make sure your NDI sources are on the same network as this Mac.")
                } actions: {
                    ProgressView().controlSize(.small)
                }
            } else {
                List(selection: selection) {
                    Section("Cameras") {
                        ForEach(discovery.sources) { source in
                            VStack(alignment: .leading, spacing: 2) {
                                Text(source.streamName)
                                if !source.machineName.isEmpty {
                                    Text(source.machineName)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                            }
                            .padding(.vertical, 2)
                            .tag(source.id)
                        }
                    }
                }
            }
        }
    }

    /// Selecting a camera plays it; a camera started remotely shows as selected.
    private var selection: Binding<String?> {
        Binding(
            get: { playback.currentSource?.id },
            set: { id in
                if let source = discovery.sources.first(where: { $0.id == id }) {
                    playback.play(source)
                }
            })
    }
}

private struct PlayerPane: View {
    @Environment(PlaybackController.self) private var playback
    let toggleFullScreen: () -> Void

    var body: some View {
        ZStack {
            Color.black
            if let session = playback.session, let source = playback.currentSource {
                VideoView(renderer: session.videoRenderer)
                    .onTapGesture(count: 2, perform: toggleFullScreen)

                if !session.hasVideo {
                    VStack(spacing: 12) {
                        ProgressView()
                        Text(session.hadVideo ? "Signal lost. Reconnecting…" : "Connecting to \(source.streamName)…")
                            .font(.headline)
                        if !source.machineName.isEmpty {
                            Text(source.machineName)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding(32)
                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16))
                }
            } else {
                ContentUnavailableView(
                    "Select a Camera",
                    systemImage: "video",
                    description: Text("Choose a camera from the sidebar."))
                    .environment(\.colorScheme, .dark)
            }
        }
        // Stay clear of the toolbar and the floating sidebar, so the picture isn't hidden
        // under them. In full screen both are hidden and the video fills the display.
    }
}

/// Hosts the renderer's display layer in SwiftUI.
private struct VideoView: NSViewRepresentable {
    let renderer: VideoRenderer

    func makeNSView(context: Context) -> LayerHostView {
        let view = LayerHostView()
        view.hostedLayer = renderer.displayLayer
        return view
    }

    func updateNSView(_ nsView: LayerHostView, context: Context) {
        // A new camera brings a new renderer.
        if nsView.hostedLayer !== renderer.displayLayer {
            nsView.hostedLayer = renderer.displayLayer
        }
    }

    final class LayerHostView: NSView {
        var hostedLayer: CALayer? {
            didSet {
                oldValue?.removeFromSuperlayer()
                guard let hostedLayer else { return }
                wantsLayer = true
                hostedLayer.frame = bounds
                layer?.addSublayer(hostedLayer)
            }
        }

        override func layout() {
            super.layout()
            CATransaction.begin()
            CATransaction.setDisableActions(true)
            hostedLayer?.frame = bounds
            CATransaction.commit()
        }
    }
}
