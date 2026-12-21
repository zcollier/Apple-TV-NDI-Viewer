import Foundation
import Network
import Observation

/// One Apple TV running VRHS Cameras, and the connection to it.
@MainActor
@Observable
final class RemoteDevice: Identifiable {
    enum ConnectionState {
        case connecting, connected, unavailable
    }

    let name: String
    nonisolated var id: String { name }

    private(set) var connectionState: ConnectionState = .connecting
    /// The latest status the Apple TV sent; nil until connected.
    private(set) var status: DeviceStatus?

    @ObservationIgnored private let endpoint: NWEndpoint
    @ObservationIgnored private var connection: JSONLineConnection?
    @ObservationIgnored private var retryTask: Task<Void, Never>?
    @ObservationIgnored private var isActive = false

    init(name: String, endpoint: NWEndpoint) {
        self.name = name
        self.endpoint = endpoint
    }

    func connect() {
        isActive = true
        retryTask?.cancel()
        connection?.cancel()
        if status == nil { connectionState = .connecting }

        let connection = JSONLineConnection(NWConnection(to: endpoint, using: RemoteProtocol.parameters()))
        connection.onReady = { [weak self, weak connection] in
            self?.connectionState = .connected
            connection?.send(RemoteCommand(action: .status))
        }
        connection.onMessage = { [weak self] data in
            guard let status = try? JSONDecoder().decode(DeviceStatus.self, from: data) else { return }
            self?.status = status
            self?.connectionState = .connected
        }
        connection.onClose = { [weak self] in
            self?.connectionLost()
        }
        self.connection = connection
        connection.start()
    }

    func disconnect() {
        isActive = false
        retryTask?.cancel()
        connection?.cancel()
        connection = nil
    }

    var iconName: String {
        switch status?.kind {
        case .mac: return "desktopcomputer"
        case .iPhone: return "iphone"
        case .iPad: return "ipad.landscape"
        case .appleTV, nil: return "appletv.fill"
        }
    }

    func play(_ source: RemoteSource) {
        connection?.send(RemoteCommand(action: .play, source: source))
    }

    func stop() {
        connection?.send(RemoteCommand(action: .stop))
    }

    private func connectionLost() {
        connection = nil
        status = nil
        connectionState = .unavailable
        guard isActive else { return }
        retryTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(3))
            guard !Task.isCancelled, let self, isActive else { return }
            connect()
        }
    }
}
