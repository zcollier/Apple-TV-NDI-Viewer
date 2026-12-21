import Foundation
import Observation
#if os(iOS)
import UIKit
#endif

/// Keys for values saved in UserDefaults.
enum SettingsKey {
    static let audioEnabled = "audioEnabled"
    static let remoteName = "remoteName"
}

/// Ties together source discovery, playback and remote control.
@MainActor
@Observable
final class AppModel {
    let discovery = NDIDiscovery()
    let playback = PlaybackController()
    /// The name the Mac controller sees this Apple TV as.
    private(set) var advertisedName: String?

    @ObservationIgnored private let remote = RemoteControlServer()
    @ObservationIgnored private var started = false

    func start() {
        guard !started else { return }
        started = true
        discovery.start()

        remote.statusProvider = { [weak self] in
            self?.status ?? DeviceStatus(
                protocolVersion: RemoteProtocol.version, kind: Self.kind, sources: [], playbackState: .idle)
        }
        remote.onCommand = { [weak self] command in self?.handle(command) }
        remote.onAdvertisedNameChange = { [weak self] name in self?.advertisedName = name }
        remote.start(name: UserDefaults.standard.string(forKey: SettingsKey.remoteName))
        broadcastWhenStatusChanges()
    }

    /// Call when the app comes back to the foreground.
    func resume() {
        remote.ensureRunning()
    }

    func setRemoteName(_ name: String) {
        UserDefaults.standard.set(name, forKey: SettingsKey.remoteName)
        remote.start(name: name)
    }

    private var status: DeviceStatus {
        DeviceStatus(
            protocolVersion: RemoteProtocol.version,
            kind: Self.kind,
            sources: discovery.sources.map(\.remote),
            nowPlaying: playback.currentSource?.remote,
            playbackState: playback.playbackState)
    }

    #if os(macOS)
    private static let kind = DeviceKind.mac
    #elseif os(tvOS)
    private static let kind = DeviceKind.appleTV
    #else
    private static let kind: DeviceKind = UIDevice.current.userInterfaceIdiom == .pad ? .iPad : .iPhone
    #endif

    private func handle(_ command: RemoteCommand) {
        switch command.action {
        case .play:
            guard let requested = command.source else { return }
            let source = discovery.sources.first { $0.name == requested.name }
                ?? NDISource(name: requested.name, url: requested.url)
            playback.play(source)
        case .stop:
            playback.stop()
        case .status:
            break
        }
    }

    /// Sends the status to connected controllers every time it changes.
    private func broadcastWhenStatusChanges() {
        withObservationTracking {
            _ = status
        } onChange: { [weak self] in
            Task { @MainActor [weak self] in
                guard let self else { return }
                remote.broadcast(status)
                broadcastWhenStatusChanges()
            }
        }
    }
}
