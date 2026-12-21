import Observation
import SwiftUI
import UIKit

/// Full-screen playback of one NDI source. Menu/Back closes it.
struct PlayerView: View {
    let source: NDISource

    @AppStorage(SettingsKey.audioEnabled) private var audioEnabled = true
    @Environment(\.dismiss) private var dismiss
    @State private var session = PlayerSession()
    @State private var audioBanner: String?
    @State private var bannerTask: Task<Void, Never>?

    var body: some View {
        ZStack {
            Color.black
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
            session.start(source: source, audioEnabled: audioEnabled)
        }
        .onDisappear {
            UIApplication.shared.isIdleTimerDisabled = false
            bannerTask?.cancel()
            session.stop()
        }
        .onChange(of: audioEnabled) { _, enabled in
            session.setAudioEnabled(enabled)
        }
        .onPlayPauseCommand {
            audioEnabled.toggle()
            showAudioBanner()
        }
        .onExitCommand {
            dismiss()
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

/// Owns the receiver for the player screen.
@MainActor
@Observable
final class PlayerSession {
    @ObservationIgnored let videoRenderer = VideoRenderer()
    @ObservationIgnored private var receiver: NDIReceiver?

    /// Video is currently arriving.
    private(set) var hasVideo = false
    /// Video arrived at some point during this session.
    private(set) var hadVideo = false

    func start(source: NDISource, audioEnabled: Bool) {
        guard receiver == nil else { return }
        let receiver = NDIReceiver(source: source, videoRenderer: videoRenderer, audioEnabled: audioEnabled)
        receiver.onVideoActivityChange = { [weak self] active in
            guard let self else { return }
            hasVideo = active
            if active { hadVideo = true }
        }
        receiver.start()
        self.receiver = receiver
    }

    func setAudioEnabled(_ enabled: Bool) {
        receiver?.audioEnabled = enabled
    }

    func stop() {
        receiver?.onVideoActivityChange = nil
        receiver?.stop()
        receiver = nil
        videoRenderer.clear()
    }
}

/// Hosts the renderer's display layer in SwiftUI.
private struct VideoLayerView: UIViewRepresentable {
    let renderer: VideoRenderer

    func makeUIView(context: Context) -> LayerHostView {
        let view = LayerHostView()
        view.backgroundColor = .black
        view.hostedLayer = renderer.displayLayer
        return view
    }

    func updateUIView(_ uiView: LayerHostView, context: Context) {}

    final class LayerHostView: UIView {
        var hostedLayer: CALayer? {
            didSet {
                oldValue?.removeFromSuperlayer()
                if let hostedLayer { layer.addSublayer(hostedLayer) }
            }
        }

        override func layoutSubviews() {
            super.layoutSubviews()
            CATransaction.begin()
            CATransaction.setDisableActions(true)
            hostedLayer?.frame = bounds
            CATransaction.commit()
        }
    }
}
