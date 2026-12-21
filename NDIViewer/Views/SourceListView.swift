import SwiftUI

struct SourceListView: View {
    @Environment(NDIDiscovery.self) private var discovery
    @State private var selectedSource: NDISource?

    var body: some View {
        NavigationStack {
            Group {
                if !discovery.isAvailable {
                    ContentUnavailableView(
                        "NDI Unavailable",
                        systemImage: "exclamationmark.triangle",
                        description: Text("The NDI library couldn't start on this device."))
                } else if discovery.sources.isEmpty {
                    ContentUnavailableView {
                        Label("Searching for NDI Sources", systemImage: "antenna.radiowaves.left.and.right")
                    } description: {
                        Text("Make sure your NDI sources are on the same network as this Apple TV.")
                    } actions: {
                        ProgressView()
                    }
                } else {
                    List(discovery.sources) { source in
                        Button {
                            selectedSource = source
                        } label: {
                            SourceRow(source: source)
                        }
                    }
                }
            }
            .navigationTitle("VRHS Auditorium - Select a Camera")
        }
        .fullScreenCover(item: $selectedSource) { source in
            PlayerView(source: source)
        }
    }
}

private struct SourceRow: View {
    let source: NDISource

    var body: some View {
        HStack(spacing: 24) {
            Image(systemName: "video")
                .font(.title2)
                .frame(width: 60)
            VStack(alignment: .leading, spacing: 4) {
                Text(source.streamName)
                    .font(.headline)
                if !source.machineName.isEmpty {
                    Text(source.machineName)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(.vertical, 8)
    }
}
