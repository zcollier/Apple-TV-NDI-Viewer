import Foundation
import Network

/// Advertises this Apple TV over Bonjour and accepts connections from the Mac controller.
@MainActor
final class RemoteControlServer {
    var onCommand: ((RemoteCommand) -> Void)?
    /// Called with the name other devices see this Apple TV as.
    var onAdvertisedNameChange: ((String?) -> Void)?
    var statusProvider: (() -> DeviceStatus)?

    private var listener: NWListener?
    private var connections: [ObjectIdentifier: JSONLineConnection] = [:]
    private var name: String?
    private var restartTask: Task<Void, Never>?

    /// Starts advertising. A nil or empty name uses the Apple TV's own name.
    func start(name: String?) {
        let trimmed = name?.trimmingCharacters(in: .whitespacesAndNewlines)
        self.name = (trimmed?.isEmpty ?? true) ? nil : trimmed
        restart()
    }

    /// Restarts the listener if it stopped, e.g. while the app was in the background.
    func ensureRunning() {
        if listener?.state != .ready { restart() }
    }

    func broadcast(_ status: DeviceStatus) {
        for connection in connections.values {
            connection.send(status)
        }
    }

    private func restart() {
        restartTask?.cancel()
        listener?.cancel()
        listener = nil

        let listener: NWListener
        do {
            listener = try NWListener(using: RemoteProtocol.parameters())
        } catch {
            scheduleRestart()
            return
        }
        listener.service = NWListener.Service(name: name, type: RemoteProtocol.serviceType)
        listener.serviceRegistrationUpdateHandler = { [weak self] change in
            MainActor.assumeIsolated {
                switch change {
                case .add(let endpoint):
                    if case .service(let name, _, _, _) = endpoint { self?.onAdvertisedNameChange?(name) }
                case .remove:
                    self?.onAdvertisedNameChange?(nil)
                @unknown default:
                    break
                }
            }
        }
        listener.stateUpdateHandler = { [weak self, weak listener] state in
            MainActor.assumeIsolated {
                guard let self, let listener, listener === self.listener else { return }
                if case .failed = state { self.scheduleRestart() }
            }
        }
        listener.newConnectionHandler = { [weak self] connection in
            MainActor.assumeIsolated { self?.accept(connection) }
        }
        listener.start(queue: .main)
        self.listener = listener
    }

    private func scheduleRestart() {
        restartTask?.cancel()
        restartTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(3))
            guard !Task.isCancelled else { return }
            self?.restart()
        }
    }

    private func accept(_ nwConnection: NWConnection) {
        let connection = JSONLineConnection(nwConnection)
        let id = ObjectIdentifier(connection)

        connection.onReady = { [weak self, weak connection] in
            guard let self, let status = statusProvider?() else { return }
            connection?.send(status)
        }
        connection.onMessage = { [weak self, weak connection] data in
            guard let self, let command = try? JSONDecoder().decode(RemoteCommand.self, from: data) else { return }
            if command.action == .status {
                if let status = statusProvider?() { connection?.send(status) }
            } else {
                onCommand?(command)
            }
        }
        connection.onClose = { [weak self] in
            self?.connections[id] = nil
        }
        connections[id] = connection
        connection.start()
    }
}
