import Foundation
import Observation

/// Owns the receiver for one source being played.
@MainActor
@Observable
final class PlayerSession {
    @ObservationIgnored let videoRenderer = VideoRenderer()
    @ObservationIgnored private var receiver: NDIReceiver?

    /// Video is currently arriving.
    private(set) var hasVideo = false
    /// Video arrived at some point during this session.
    private(set) var hadVideo = false

    func start(source: NDISource, audioEnabled: Bool,
               lowBandwidth: Bool = false, receiverName: String = "Apple TV NDI Viewer") {
        guard receiver == nil else { return }
        let receiver = NDIReceiver(source: source, videoRenderer: videoRenderer, audioEnabled: audioEnabled,
                                   lowBandwidth: lowBandwidth, receiverName: receiverName)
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
