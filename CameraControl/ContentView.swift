import SwiftUI

struct ContentView: View {
    @Environment(DeviceBrowser.self) private var browser

    var body: some View {
        Group {
            if browser.devices.isEmpty {
                ContentUnavailableView {
                    Label("No Viewers Found", systemImage: "appletv")
                } description: {
                    Text("Open VRHS Cameras on each Apple TV, Mac, iPhone or iPad. Devices on this network that are running it appear here automatically.")
                } actions: {
                    ProgressView().controlSize(.small)
                    #if os(macOS)
                    HelpLink()
                    #endif
                }
            } else {
                ScrollView {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 320), spacing: 16, alignment: .top)], spacing: 16) {
                        ForEach(browser.devices) { device in
                            DeviceCard(device: device)
                        }
                    }
                    .padding(20)
                }
            }
        }
        #if os(macOS)
        .frame(minWidth: 420, minHeight: 320)
        #endif
    }
}

private struct DeviceCard: View {
    let device: RemoteDevice
    #if os(macOS)
    @AppStorage(PreviewSettings.showLivePreviews) private var showLivePreviews = true
    #endif

    private var nowPlaying: RemoteSource? { device.status?.nowPlaying }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                Image(systemName: device.iconName)
                    .font(.title2)
                    .foregroundStyle(.secondary)
                Text(device.name)
                    .font(.title3.weight(.semibold))
                    .lineLimit(1)
                Spacer()
            }

            StatusLine(device: device)

            #if os(macOS)
            if showLivePreviews, device.status != nil {
                LivePreview(source: device.status?.playbackState == .idle ? nil : nowPlaying)
            }
            #endif

            Divider()

            if let status = device.status {
                if status.sources.isEmpty {
                    Text("This device hasn't found any NDI sources.")
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.vertical, 8)
                } else {
                    VStack(spacing: 4) {
                        ForEach(status.sources) { source in
                            SourceButton(source: source, isCurrent: source.name == nowPlaying?.name) {
                                device.play(source)
                            }
                        }
                    }
                }

                HStack {
                    Spacer()
                    Button {
                        device.stop()
                    } label: {
                        Label("Stop", systemImage: "stop.fill")
                    }
                    .disabled(nowPlaying == nil)
                }
            } else {
                Text(device.connectionState == .unavailable
                     ? "Make sure VRHS Cameras is open on this device and the device is awake."
                     : "Connecting…")
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.vertical, 8)
            }
        }
        .padding(16)
        .background(.background.secondary, in: RoundedRectangle(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(.separator))
    }
}

private struct StatusLine: View {
    let device: RemoteDevice

    var body: some View {
        HStack(spacing: 8) {
            Circle()
                .fill(color)
                .frame(width: 10, height: 10)
            Text(text)
                .lineLimit(2)
        }
    }

    private var text: String {
        switch device.connectionState {
        case .connecting: return "Connecting…"
        case .unavailable: return "Not responding"
        case .connected: break
        }
        guard let status = device.status, let source = status.nowPlaying else { return "Not playing" }
        let name = source.streamName
        switch status.playbackState {
        case .idle: return "Not playing"
        case .connecting: return "Starting “\(name)”…"
        case .playing: return "Playing “\(name)”"
        case .signalLost: return "“\(name)”: signal lost"
        }
    }

    private var color: Color {
        switch device.connectionState {
        case .connecting: return .gray
        case .unavailable: return .red
        case .connected: break
        }
        switch device.status?.playbackState ?? .idle {
        case .idle: return .gray
        case .connecting, .signalLost: return .orange
        case .playing: return .green
        }
    }
}

private struct SourceButton: View {
    let source: RemoteSource
    let isCurrent: Bool
    let action: () -> Void

    #if os(macOS)
    @Environment(CameraPreview.self) private var preview
    @Environment(\.openWindow) private var openWindow
    @State private var isHovering = false

    private var isPreviewing: Bool { preview.source?.name == source.name }

    private func openPreview() {
        preview.show(source)
        openWindow(id: CameraPreview.windowID)
    }
    #endif

    var body: some View {
        #if os(macOS)
        row
            .overlay(alignment: .trailing) {
                if isHovering || isPreviewing {
                    Button(action: openPreview) {
                        Image(systemName: isPreviewing ? "eye.fill" : "eye")
                            .foregroundStyle(isPreviewing ? Color.accentColor : .secondary)
                            .frame(width: 28, height: 28)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .padding(.trailing, 6)
                    .help("Preview “\(source.streamName)” on this Mac")
                    .accessibilityLabel("Preview \(source.streamName)")
                }
            }
            .onHover { isHovering = $0 }
            .contextMenu {
                Button("Show on This Screen", action: action)
                Button("Preview on This Mac", action: openPreview)
            }
        #else
        row
        #endif
    }

    private var row: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Image(systemName: isCurrent ? "play.circle.fill" : "video")
                    .foregroundStyle(isCurrent ? Color.accentColor : .secondary)
                    .frame(width: 20)
                VStack(alignment: .leading, spacing: 2) {
                    Text(source.streamName)
                        .fontWeight(isCurrent ? .semibold : .regular)
                    if !source.machineName.isEmpty {
                        Text(source.machineName)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                Spacer()
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .contentShape(Rectangle())
            .background(
                isCurrent ? Color.accentColor.opacity(0.15) : Color.clear,
                in: RoundedRectangle(cornerRadius: 8))
        }
        .buttonStyle(.plain)
        .help(isCurrent ? "Now playing" : "Show “\(source.streamName)” on this device")
    }
}

#if os(macOS)
/// Opens the Help window at its start.
private struct HelpLink: View {
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        Button("How does this work?") {
            openWindow(id: "help")
        }
        .buttonStyle(.link)
    }
}
#endif
