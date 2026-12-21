import SwiftUI
import UIKit

/// Full-screen playback of the current source. Menu/Back closes it.
struct PlayerView: View {
    @Environment(PlaybackController.self) private var playback
    @AppStorage(SettingsKey.audioEnabled) private var audioEnabled = true
    @State private var audioBanner: String?
    @State private var bannerTask: Task<Void, Never>?

    var body: some View {
        ZStack {
            Color.black
            if let session = playback.session, let source = playback.currentSource {
                VideoLayerView(renderer: session.videoRenderer)

                if !session.hasVideo {
                    VStack(spacing: 24) {
                        ProgressView()
                        Text(session.hadVideo ? "Signal lost. Reconnecting…" : "Connecting to \(source.streamName)…")
                            .font(.headline)
                        if !source.machineName.isEmpty {
                            Text(source.machineName)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding(48)
                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 24))
                }
            }

            if let audioBanner {
                VStack {
                    Label(audioBanner, systemImage: audioEnabled ? "speaker.wave.2.fill" : "speaker.slash.fill")
                        .font(.headline)
                        .padding(.horizontal, 32)
                        .padding(.vertical, 16)
                        .background(.ultraThinMaterial, in: Capsule())
                    Spacer()
                }
                .padding(.top, 60)
                .transition(.opacity)
            }
        }
        .ignoresSafeArea()
        .focusable()
        .onAppear {
            UIApplication.shared.isIdleTimerDisabled = true
        }
        .onDisappear {
            UIApplication.shared.isIdleTimerDisabled = false
            bannerTask?.cancel()
        }
        .onChange(of: audioEnabled) { _, enabled in
            playback.session?.setAudioEnabled(enabled)
        }
        .onPlayPauseCommand {
            audioEnabled.toggle()
            showAudioBanner()
        }
        .onExitCommand {
            playback.stop()
        }
    }

    private func showAudioBanner() {
        bannerTask?.cancel()
        withAnimation { audioBanner = audioEnabled ? "Audio On" : "Audio Off" }
        bannerTask = Task {
            try? await Task.sleep(for: .seconds(1.5))
            guard !Task.isCancelled else { return }
            withAnimation { audioBanner = nil }
        }
    }
}
