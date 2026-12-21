#if os(macOS)
import AppKit
import SwiftUI

enum PreviewSettings {
    /// UserDefaults key for the View › Show Live Previews setting.
    static let showLivePreviews = "showLivePreviews"
}

/// A live, silent picture of the camera a screen is playing, shown on its card.
///
/// It receives the camera's low-bandwidth NDI preview stream directly, so it
/// shows the camera itself rather than a capture of the screen. This app only
/// watches: it never advertises itself as a screen.
struct LivePreview: View {
    /// What the screen is playing; nil when it isn't playing anything.
    let source: RemoteSource?

    @State private var session: PlayerSession?
    @Environment(CameraPreview.self) private var preview
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        ZStack {
            Color.black
            if let session {
                NDIVideoView(renderer: session.videoRenderer)
            }
            overlay
        }
        .aspectRatio(16 / 9, contentMode: .fit)
        .clipShape(RoundedRectangle(cornerRadius: 8))
        .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(.separator))
        .contentShape(Rectangle())
        .onTapGesture(count: 2) { openPreview() }
        .help(source.map { "Double-click to check “\($0.streamName)” at full size" } ?? "")
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(source.map { "Live preview of \($0.streamName)" } ?? "No preview")
        .accessibilityAction(named: "Open in Preview Window") { openPreview() }
        // Starts receiving when the card appears or the camera changes, and
        // stops when it scrolls away or the window closes.
        .task(id: source?.name) {
            await receive()
        }
    }

    @ViewBuilder
    private var overlay: some View {
        if source == nil {
            PreviewMessage(systemImage: "tv", text: "Not playing")
        } else if !NDILibrary.isAvailable {
            PreviewMessage(systemImage: "exclamationmark.triangle", text: "Preview unavailable")
        } else if let session, !session.hasVideo {
            if session.hadVideo {
                PreviewMessage(systemImage: "wifi.exclamationmark", text: "No signal")
            } else {
                ProgressView()
                    .controlSize(.small)
                    .tint(.white)
            }
        }
    }

    private func openPreview() {
        guard let source else { return }
        preview.show(source)
        openWindow(id: CameraPreview.windowID)
    }

    private func receive() async {
        guard let source else {
            session = nil
            return
        }
        let newSession = PlayerSession()
        newSession.start(
            source: NDISource(name: source.name, url: source.url),
            audioEnabled: false,
            lowBandwidth: true,
            receiverName: "VRHS Auditorium Monitors")
        session = newSession

        // Run until SwiftUI cancels this task.
        while !Task.isCancelled {
            try? await Task.sleep(for: .seconds(3600))
        }
        newSession.stop()
        if session === newSession { session = nil }
    }
}

struct PreviewMessage: View {
    let systemImage: String
    let text: String

    var body: some View {
        VStack(spacing: 6) {
            Image(systemName: systemImage)
                .font(.title2)
            Text(text)
                .font(.callout)
        }
        .foregroundStyle(.white.opacity(0.6))
    }
}

/// Shows a VideoRenderer's display layer.
struct NDIVideoView: NSViewRepresentable {
    let renderer: VideoRenderer

    func makeNSView(context: Context) -> LayerHostView {
        let view = LayerHostView()
        view.hostedLayer = renderer.displayLayer
        return view
    }

    func updateNSView(_ nsView: LayerHostView, context: Context) {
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

/// View › Show Live Previews.
struct LivePreviewCommands: Commands {
    @AppStorage(PreviewSettings.showLivePreviews) private var showLivePreviews = true

    var body: some Commands {
        CommandGroup(before: .toolbar) {
            Toggle("Show Live Previews", isOn: $showLivePreviews)
                .keyboardShortcut("p", modifiers: [.command, .option])
            Divider()
        }
    }
}
#endif
