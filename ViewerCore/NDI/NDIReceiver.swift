import Foundation

/// Connects to one NDI source and feeds its video and audio to the renderers.
/// Frames are captured on a dedicated background thread.
final class NDIReceiver: @unchecked Sendable {
    /// Called on the main thread when video starts (true) or stops (false) arriving.
    var onVideoActivityChange: ((Bool) -> Void)?

    private let source: NDISource
    private let videoRenderer: VideoRenderer
    private let lowBandwidth: Bool
    private let receiverName: String
    private let audioPlayer = AudioPlayer()

    private let lock = NSLock()
    private var _isRunning = false
    private var _audioEnabled: Bool

    /// How long without a video frame before we consider the signal lost.
    private let signalLostAfter: TimeInterval = 2

    /// - Parameters:
    ///   - lowBandwidth: Receive the source's small preview stream instead of
    ///     full quality, for thumbnails.
    ///   - receiverName: How this receiver appears in NDI monitoring tools.
    init(source: NDISource, videoRenderer: VideoRenderer, audioEnabled: Bool,
         lowBandwidth: Bool = false, receiverName: String = "Apple TV NDI Viewer") {
        self.source = source
        self.videoRenderer = videoRenderer
        self._audioEnabled = audioEnabled
        self.lowBandwidth = lowBandwidth
        self.receiverName = receiverName
    }

    var audioEnabled: Bool {
        get { lock.withLock { _audioEnabled } }
        set {
            lock.withLock { _audioEnabled = newValue }
            if !newValue { audioPlayer.stop() }
        }
    }

    private var isRunning: Bool {
        get { lock.withLock { _isRunning } }
        set { lock.withLock { _isRunning = newValue } }
    }

    func start() {
        guard !isRunning, NDILibrary.isAvailable else { return }
        isRunning = true
        let thread = Thread { [self] in captureLoop() }
        thread.name = "NDI capture"
        thread.qualityOfService = .userInteractive
        thread.start()
    }

    /// Asks the capture thread to finish; it disconnects within a fraction of a second.
    func stop() {
        isRunning = false
    }

    // MARK: - Capture thread

    private func makeReceiver() -> NDIlib_recv_instance_t? {
        var settings = NDIlib_recv_create_v3_t()
        settings.color_format = NDIlib_recv_color_format_BGRX_BGRA
        settings.bandwidth = lowBandwidth ? NDIlib_recv_bandwidth_lowest : NDIlib_recv_bandwidth_highest
        settings.allow_video_fields = false

        // NDI copies these strings, so they only need to live for the create call.
        let name = strdup(source.name)
        let url = source.url.isEmpty ? nil : strdup(source.url)
        let receiverName = strdup(self.receiverName)
        defer { free(name); free(url); free(receiverName) }

        settings.source_to_connect_to.p_ndi_name = UnsafePointer(name)
        settings.source_to_connect_to.p_url_address = UnsafePointer(url)
        settings.p_ndi_recv_name = UnsafePointer(receiverName)
        return NDIlib_recv_create_v3(&settings)
    }

    private func captureLoop() {
        guard let receiver = makeReceiver() else {
            isRunning = false
            return
        }

        var receivingVideo = false
        var lastVideoFrame = Date.distantPast

        while isRunning {
            var video = NDIlib_video_frame_v2_t()
            var audio = NDIlib_audio_frame_v3_t()
            let wantAudio = audioEnabled

            // Passing nil for audio tells NDI to discard it.
            let frameType = wantAudio
                ? NDIlib_recv_capture_v3(receiver, &video, &audio, nil, 250)
                : NDIlib_recv_capture_v3(receiver, &video, nil, nil, 250)

            switch frameType {
            case NDIlib_frame_type_video:
                let shown = videoRenderer.enqueue(video)
                NDIlib_recv_free_video_v2(receiver, &video)
                if shown {
                    lastVideoFrame = Date()
                    if !receivingVideo {
                        receivingVideo = true
                        notifyVideoActivity(true)
                    }
                }
            case NDIlib_frame_type_audio:
                if audioEnabled { audioPlayer.play(audio) }
                NDIlib_recv_free_audio_v3(receiver, &audio)
            default:
                break
            }

            if receivingVideo, Date().timeIntervalSince(lastVideoFrame) > signalLostAfter {
                receivingVideo = false
                notifyVideoActivity(false)
            }
        }

        NDIlib_recv_destroy(receiver)
        audioPlayer.stop()
    }

    private func notifyVideoActivity(_ active: Bool) {
        DispatchQueue.main.async { [weak self] in
            self?.onVideoActivityChange?(active)
        }
    }
}
