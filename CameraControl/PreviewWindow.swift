#if os(macOS)
import SwiftUI

/// The camera shown in the Preview window: one at a time, at full quality,
/// for checking a shot before sending it to a screen. Watching it here never
/// changes what any screen shows.
@MainActor
@Observable
final class CameraPreview {
    static let windowID = "preview"

    private(set) var source: RemoteSource?
    private(set) var session: PlayerSession?

    /// Off by default each time, so a camera's sound never starts unexpectedly.
    var audioEnabled = false {
        didSet { session?.setAudioEnabled(audioEnabled) }
    }

    func show(_ source: RemoteSource) {
        guard source.name != self.source?.name else { return }
        session?.stop()
        let newSession = PlayerSession()
        newSession.start(
            source: NDISource(name: source.name, url: source.url),
            audioEnabled: audioEnabled,
            receiverName: "VRHS Auditorium Monitors")
        session = newSession
        self.source = source
    }

    func stop() {
        session?.stop()
        session = nil
        source = nil
        audioEnabled = false
    }
}

struct PreviewWindow: View {
    @Environment(CameraPreview.self) private var preview
    @Environment(DeviceBrowser.self) private var browser

    var body: some View {
        @Bindable var preview = preview

        ZStack {
            Color.black
            if let session = preview.session {
                NDIVideoView(renderer: session.videoRenderer)
                    .id(ObjectIdentifier(session))
            }
            overlay
        }
        .frame(minWidth: 480, minHeight: 270)
        .navigationTitle(preview.source.map { "Preview: \($0.streamName)" } ?? "Camera Preview")
        .navigationSubtitle(preview.source?.machineName ?? "")
        .toolbar {
            ToolbarItemGroup {
                Toggle(isOn: $preview.audioEnabled) {
                    Label(preview.audioEnabled ? "Sound On" : "Sound Off",
                          systemImage: preview.audioEnabled ? "speaker.wave.2.fill" : "speaker.slash.fill")
                }
                .help(preview.audioEnabled ? "Mute this preview" : "Play this camera's sound on this Mac")
                .disabled(preview.source == nil)

                ShowOnMenu(source: preview.source)
            }
        }
        // Stop receiving the full-quality stream as soon as the window closes.
        .onDisappear { preview.stop() }
    }

    @ViewBuilder
    private var overlay: some View {
        if preview.source == nil {
            PreviewMessage(systemImage: "eye",
                           text: "To check a camera here, hover over it on a screen's card and click the eye button.")
                .multilineTextAlignment(.center)
                .padding(40)
        } else if !NDILibrary.isAvailable {
            PreviewMessage(systemImage: "exclamationmark.triangle", text: "Preview unavailable")
        } else if let session = preview.session, !session.hasVideo {
            if session.hadVideo {
                PreviewMessage(systemImage: "wifi.exclamationmark", text: "No signal")
            } else {
                ProgressView()
                    .tint(.white)
            }
        }
    }
}

/// Sends the previewed camera to one screen, or to all of them.
private struct ShowOnMenu: View {
    @Environment(DeviceBrowser.self) private var browser
    let source: RemoteSource?

    private var screens: [RemoteDevice] {
        browser.devices.filter { $0.status != nil }
    }

    var body: some View {
        Menu {
            if let source {
                if screens.isEmpty {
                    Text("No screens found")
                } else {
                    ForEach(screens) { device in
                        Button {
                            device.play(source)
                        } label: {
                            if device.status?.nowPlaying?.name == source.name {
                                Label(device.name, systemImage: "checkmark")
                            } else {
                                Text(device.name)
                            }
                        }
                    }
                    if screens.count > 1 {
                        Divider()
                        Button("All Screens") {
                            screens.forEach { $0.play(source) }
                        }
                    }
                }
            }
        } label: {
            Label("Show On", systemImage: "rectangle.on.rectangle")
        }
        .menuIndicator(.visible)
        .help("Show this camera on a screen")
        .disabled(source == nil)
    }
}
#endif
