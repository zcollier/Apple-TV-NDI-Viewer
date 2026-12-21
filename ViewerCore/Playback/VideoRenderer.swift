import AVFoundation
import CoreVideo

/// Turns NDI video frames into images shown by an AVSampleBufferDisplayLayer.
final class VideoRenderer: @unchecked Sendable {
    let displayLayer = AVSampleBufferDisplayLayer()

    // Only touched on the capture thread.
    private var pool: CVPixelBufferPool?
    private var poolWidth = 0
    private var poolHeight = 0
    private var formatDescription: CMVideoFormatDescription?

    init() {
        displayLayer.videoGravity = .resizeAspect
        displayLayer.backgroundColor = CGColor(red: 0, green: 0, blue: 0, alpha: 1)
    }

    /// Copies a BGRA/BGRX frame and queues it for immediate display.
    /// Called on the capture thread. Returns true if the frame was queued.
    func enqueue(_ frame: NDIlib_video_frame_v2_t) -> Bool {
        guard frame.FourCC == NDIlib_FourCC_video_type_BGRA || frame.FourCC == NDIlib_FourCC_video_type_BGRX,
              let source = frame.p_data,
              frame.xres > 0, frame.yres > 0
        else { return false }

        let renderer = displayLayer.sampleBufferRenderer
        if renderer.status == .failed {
            renderer.flush()
        }
        // If the display is behind, drop this frame rather than add latency.
        guard renderer.isReadyForMoreMediaData else { return true }

        let width = Int(frame.xres)
        let height = Int(frame.yres)
        guard let pixelBuffer = makePixelBuffer(width: width, height: height) else { return false }

        CVPixelBufferLockBaseAddress(pixelBuffer, [])
        if let destination = CVPixelBufferGetBaseAddress(pixelBuffer) {
            let destinationStride = CVPixelBufferGetBytesPerRow(pixelBuffer)
            let sourceStride = Int(frame.line_stride_in_bytes)
            if destinationStride == sourceStride {
                memcpy(destination, source, sourceStride * height)
            } else {
                let rowBytes = min(width * 4, sourceStride, destinationStride)
                for row in 0..<height {
                    memcpy(destination + row * destinationStride, source + row * sourceStride, rowBytes)
                }
            }
        }
        CVPixelBufferUnlockBaseAddress(pixelBuffer, [])

        applyPixelAspectRatio(to: pixelBuffer, frame: frame)

        guard let sampleBuffer = makeSampleBuffer(from: pixelBuffer) else { return false }
        renderer.enqueue(sampleBuffer)
        return true
    }

    /// Removes the last image, e.g. when leaving the player.
    func clear() {
        displayLayer.sampleBufferRenderer.flush(removingDisplayedImage: true, completionHandler: nil)
    }

    // MARK: - Helpers

    private func makePixelBuffer(width: Int, height: Int) -> CVPixelBuffer? {
        if pool == nil || width != poolWidth || height != poolHeight {
            let attributes: [CFString: Any] = [
                kCVPixelBufferPixelFormatTypeKey: kCVPixelFormatType_32BGRA,
                kCVPixelBufferWidthKey: width,
                kCVPixelBufferHeightKey: height,
                kCVPixelBufferIOSurfacePropertiesKey: [:] as CFDictionary,
                kCVPixelBufferMetalCompatibilityKey: true,
            ]
            var newPool: CVPixelBufferPool?
            CVPixelBufferPoolCreate(kCFAllocatorDefault, nil, attributes as CFDictionary, &newPool)
            pool = newPool
            poolWidth = width
            poolHeight = height
            formatDescription = nil
        }
        guard let pool else { return nil }
        var buffer: CVPixelBuffer?
        CVPixelBufferPoolCreatePixelBuffer(kCFAllocatorDefault, pool, &buffer)
        return buffer
    }

    /// Most NDI video has square pixels; this handles the rare anamorphic source.
    private func applyPixelAspectRatio(to pixelBuffer: CVPixelBuffer, frame: NDIlib_video_frame_v2_t) {
        guard frame.picture_aspect_ratio > 0 else { return }
        let pixelAspect = Double(frame.picture_aspect_ratio) * Double(frame.yres) / Double(frame.xres)
        guard abs(pixelAspect - 1) > 0.01 else { return }
        let ratio: [CFString: Any] = [
            kCVImageBufferPixelAspectRatioHorizontalSpacingKey: Int((pixelAspect * 1000).rounded()),
            kCVImageBufferPixelAspectRatioVerticalSpacingKey: 1000,
        ]
        CVBufferSetAttachment(pixelBuffer, kCVImageBufferPixelAspectRatioKey, ratio as CFDictionary, .shouldPropagate)
    }

    private func makeSampleBuffer(from pixelBuffer: CVPixelBuffer) -> CMSampleBuffer? {
        if formatDescription == nil
            || !CMVideoFormatDescriptionMatchesImageBuffer(formatDescription!, imageBuffer: pixelBuffer) {
            var description: CMVideoFormatDescription?
            CMVideoFormatDescriptionCreateForImageBuffer(
                allocator: kCFAllocatorDefault, imageBuffer: pixelBuffer, formatDescriptionOut: &description)
            formatDescription = description
        }
        guard let formatDescription else { return nil }

        var timing = CMSampleTimingInfo(duration: .invalid, presentationTimeStamp: .invalid, decodeTimeStamp: .invalid)
        var sampleBuffer: CMSampleBuffer?
        CMSampleBufferCreateReadyWithImageBuffer(
            allocator: kCFAllocatorDefault,
            imageBuffer: pixelBuffer,
            formatDescription: formatDescription,
            sampleTiming: &timing,
            sampleBufferOut: &sampleBuffer)
        guard let sampleBuffer else { return nil }

        // Show each frame as soon as it arrives, for the lowest latency.
        if let attachments = CMSampleBufferGetSampleAttachmentsArray(sampleBuffer, createIfNecessary: true),
           CFArrayGetCount(attachments) > 0 {
            let dictionary = unsafeBitCast(CFArrayGetValueAtIndex(attachments, 0), to: CFMutableDictionary.self)
            CFDictionarySetValue(
                dictionary,
                Unmanaged.passUnretained(kCMSampleAttachmentKey_DisplayImmediately).toOpaque(),
                Unmanaged.passUnretained(kCFBooleanTrue).toOpaque())
        }
        return sampleBuffer
    }
}
