import SwiftUI
import UIKit

/// Full-screen playback. Tap the video to show or hide the controls.
struct CameraPlayerView: View {
    @Environment(PlaybackController.self) private var playback
    @AppStorage(SettingsKey.audioEnabled) private var audioEnabled = true
    @State private var controlsVisible = true
    @State private var hideTask: Task<Void, Never>?

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            if let session = playback.session, let source = playback.currentSource {
                VideoLayerView(renderer: session.videoRenderer)
                    .ignoresSafeArea()

                if !session.hasVideo {
                    VStack(spacing: 16) {
                        ProgressView()
                            .controlSize(.large)
                        Text(session.hadVideo ? "Signal lost. Reconnecting…" : "Connecting to \(source.streamName)…")
                            .font(.headline)
                        if !source.machineName.isEmpty {
                            Text(source.machineName)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding(32)
                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 20))
                    .environment(\.colorScheme, .dark)
                }
            }

            if controlsVisible {
                controls
                    .transition(.opacity)
            }
        }
        .contentShape(Rectangle())
        .onTapGesture { toggleControls() }
        .statusBarHidden(!controlsVisible)
        .persistentSystemOverlays(controlsVisible ? .automatic : .hidden)
        .onAppear {
            UIApplication.shared.isIdleTimerDisabled = true
            scheduleHide()
        }
        .onDisappear {
            UIApplication.shared.isIdleTimerDisabled = false
            hideTask?.cancel()
        }
        .onChange(of: audioEnabled) { _, enabled in
            playback.session?.setAudioEnabled(enabled)
        }
    }

    private var controls: some View {
        VStack {
            HStack(spacing: 12) {
                Button {
                    playback.stop()
                } label: {
                    Image(systemName: "xmark")
                        .font(.headline)
                        .frame(width: 44, height: 44)
                }
                .accessibilityLabel("Close")

                VStack(alignment: .leading, spacing: 2) {
                    Text(playback.currentSource?.streamName ?? "")
                        .font(.headline)
                    if let machine = playback.currentSource?.machineName, !machine.isEmpty {
                        Text(machine)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .lineLimit(1)

                Spacer()

                Button {
                    audioEnabled.toggle()
                    scheduleHide()
                } label: {
                    Image(systemName: audioEnabled ? "speaker.wave.2.fill" : "speaker.slash.fill")
                        .font(.headline)
                        .frame(width: 44, height: 44)
                }
                .accessibilityLabel(audioEnabled ? "Turn audio off" : "Turn audio on")
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 4)
            .background(.ultraThinMaterial, in: Capsule())
            .padding()

            Spacer()
        }
        .foregroundStyle(.white)
        .environment(\.colorScheme, .dark)
    }

    private func toggleControls() {
        withAnimation { controlsVisible.toggle() }
        if controlsVisible { scheduleHide() }
    }

    /// Hides the controls after a few seconds without a tap.
    private func scheduleHide() {
        hideTask?.cancel()
        hideTask = Task {
            try? await Task.sleep(for: .seconds(4))
            guard !Task.isCancelled else { return }
            withAnimation { controlsVisible = false }
        }
    }
}
