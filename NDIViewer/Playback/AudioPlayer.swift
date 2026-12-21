import AVFoundation

/// Plays NDI audio frames (planar 32-bit float) through AVAudioEngine.
/// Thread-safe: frames arrive on the capture thread; stop() can come from anywhere.
final class AudioPlayer: @unchecked Sendable {
    private let lock = NSLock()
    private var engine: AVAudioEngine?
    private var playerNode: AVAudioPlayerNode?
    private var format: AVAudioFormat?
    private var lastStartFailure: Date?

    /// Audio waiting to play, kept short so sound doesn't drift behind the picture.
    private let queueLock = NSLock()
    private var queuedFrames: AVAudioFrameCount = 0
    private var generation = 0
    private let maxQueuedSeconds = 0.2

    func play(_ frame: NDIlib_audio_frame_v3_t) {
        guard frame.FourCC == NDIlib_FourCC_audio_type_FLTP,
              let data = frame.p_data,
              frame.no_samples > 0, frame.no_channels > 0, frame.sample_rate > 0
        else { return }

        lock.lock()
        defer { lock.unlock() }

        // Play the first two channels (stereo); mono stays mono.
        let channels = AVAudioChannelCount(min(Int(frame.no_channels), 2))
        let sampleRate = Double(frame.sample_rate)

        if format?.sampleRate != sampleRate || format?.channelCount != channels || engine?.isRunning != true {
            guard configure(sampleRate: sampleRate, channels: channels) else { return }
        }
        guard let format, let playerNode else { return }

        let samples = AVAudioFrameCount(frame.no_samples)
        let currentGeneration: Int = queueLock.withLock {
            Double(queuedFrames + samples) / sampleRate > maxQueuedSeconds ? -1 : generation
        }
        guard currentGeneration >= 0 else { return } // Too far behind: drop this chunk.

        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: samples),
              let output = buffer.floatChannelData
        else { return }
        buffer.frameLength = samples

        let channelStride = Int(frame.channel_stride_in_bytes)
        let bytesPerChannel = Int(samples) * MemoryLayout<Float>.size
        for channel in 0..<Int(channels) {
            memcpy(output[channel], data + channel * channelStride, bytesPerChannel)
        }

        queueLock.withLock { queuedFrames += samples }
        playerNode.scheduleBuffer(buffer, completionCallbackType: .dataConsumed) { [weak self] _ in
            guard let self else { return }
            queueLock.withLock {
                if self.generation == currentGeneration {
                    self.queuedFrames -= min(self.queuedFrames, samples)
                }
            }
        }
    }

    func stop() {
        lock.withLock { teardown() }
    }

    /// Call with `lock` held.
    private func configure(sampleRate: Double, channels: AVAudioChannelCount) -> Bool {
        teardown()

        // Don't retry a failing audio engine on every frame.
        if let lastStartFailure, Date().timeIntervalSince(lastStartFailure) < 1 { return false }

        guard let newFormat = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: channels) else {
            return false
        }
        let newEngine = AVAudioEngine()
        let newNode = AVAudioPlayerNode()
        newEngine.attach(newNode)
        newEngine.connect(newNode, to: newEngine.mainMixerNode, format: newFormat)
        do {
            try newEngine.start()
        } catch {
            lastStartFailure = Date()
            return false
        }
        newNode.play()

        engine = newEngine
        playerNode = newNode
        format = newFormat
        lastStartFailure = nil
        return true
    }

    /// Call with `lock` held.
    private func teardown() {
        queueLock.withLock {
            generation += 1
            queuedFrames = 0
        }
        playerNode?.stop()
        engine?.stop()
        playerNode = nil
        engine = nil
        format = nil
    }
}
