import Foundation
import Network

// The messages the Mac controller and the Apple TV app exchange.
// Each message is one line of JSON over a TCP connection.
//   Apple TV → Mac: DeviceStatus, sent on connect and whenever anything changes.
//   Mac → Apple TV: RemoteCommand.

enum RemoteProtocol {
    /// Bonjour service type the Apple TV app advertises.
    static let serviceType = "_ndiviewer._tcp"
    static let version = 1

    /// TCP with keepalive, so a vanished peer is noticed within about 10 seconds.
    static func parameters() -> NWParameters {
        let tcp = NWProtocolTCP.Options()
        tcp.noDelay = true
        tcp.enableKeepalive = true
        tcp.keepaliveIdle = 4
        tcp.keepaliveInterval = 2
        tcp.keepaliveCount = 3
        return NWParameters(tls: nil, tcp: tcp)
    }
}

/// An NDI source, as sent over the network.
struct RemoteSource: Codable, Hashable, Identifiable, Sendable {
    var name: String
    var url: String
    var id: String { name }

    var streamName: String { NDIName.streamName(name) }
    var machineName: String { NDIName.machineName(name) }
}

enum RemotePlaybackState: String, Codable, Sendable {
    case idle, connecting, playing, signalLost
}

enum DeviceKind: String, Codable, Sendable {
    case appleTV, mac, iPhone, iPad
}

struct DeviceStatus: Codable, Equatable, Sendable {
    var protocolVersion: Int
    /// Missing from older Apple TV builds, which are always Apple TVs.
    var kind: DeviceKind?
    var sources: [RemoteSource]
    var nowPlaying: RemoteSource?
    var playbackState: RemotePlaybackState
}

struct RemoteCommand: Codable, Sendable {
    enum Action: String, Codable, Sendable {
        case play, stop, status
    }

    var action: Action
    var source: RemoteSource?
}

/// Splits NDI names of the form "MACHINE (Stream Name)".
enum NDIName {
    static func streamName(_ name: String) -> String {
        guard let open = name.firstIndex(of: "("), name.hasSuffix(")") else { return name }
        return String(name[name.index(after: open)..<name.index(before: name.endIndex)])
    }

    static func machineName(_ name: String) -> String {
        guard let open = name.firstIndex(of: "(") else { return "" }
        return name[..<open].trimmingCharacters(in: .whitespaces)
    }
}

/// Wraps an NWConnection to send and receive newline-separated JSON.
/// Everything runs on the main queue.
final class JSONLineConnection {
    var onReady: (() -> Void)?
    var onMessage: ((Data) -> Void)?
    /// Called once when the connection fails or the other side closes it.
    var onClose: (() -> Void)?

    private let connection: NWConnection
    private var buffer = Data()
    private var closed = false

    init(_ connection: NWConnection) {
        self.connection = connection
    }

    func start() {
        connection.stateUpdateHandler = { [weak self] state in
            switch state {
            case .ready: self?.onReady?()
            case .failed, .waiting: self?.close()
            case .cancelled: self?.close()
            default: break
            }
        }
        receive()
        connection.start(queue: .main)
    }

    func send<T: Encodable>(_ message: T) {
        guard !closed, var data = try? JSONEncoder().encode(message) else { return }
        data.append(0x0A)
        connection.send(content: data, completion: .contentProcessed { _ in })
    }

    /// Closes without calling onClose.
    func cancel() {
        onReady = nil
        onMessage = nil
        onClose = nil
        close()
    }

    private func close() {
        guard !closed else { return }
        closed = true
        connection.cancel()
        let handler = onClose
        onClose = nil
        handler?()
    }

    private func receive() {
        connection.receive(minimumIncompleteLength: 1, maximumLength: 65_536) { [weak self] data, _, isComplete, error in
            guard let self, !closed else { return }
            if let data, !data.isEmpty {
                buffer.append(data)
                while let newline = buffer.firstIndex(of: 0x0A) {
                    let line = Data(buffer[buffer.startIndex..<newline])
                    buffer.removeSubrange(buffer.startIndex...newline)
                    if !line.isEmpty { onMessage?(line) }
                }
                if buffer.count > 1_000_000 { buffer.removeAll() } // Ignore a runaway message.
            }
            if isComplete || error != nil {
                close()
            } else {
                receive()
            }
        }
    }
}
