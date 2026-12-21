import Foundation
import Network
import Observation

/// Finds Apple TVs running VRHS Cameras via Bonjour and keeps a connection to each.
@MainActor
@Observable
final class DeviceBrowser {
    private(set) var devices: [RemoteDevice] = []

    @ObservationIgnored private var browser: NWBrowser?
    @ObservationIgnored private var restartTask: Task<Void, Never>?

    func start() {
        restartTask?.cancel()
        browser?.cancel()

        let browser = NWBrowser(
            for: .bonjour(type: RemoteProtocol.serviceType, domain: nil),
            using: RemoteProtocol.parameters())
        browser.browseResultsChangedHandler = { [weak self] results, _ in
            MainActor.assumeIsolated { self?.update(results) }
        }
        browser.stateUpdateHandler = { [weak self, weak browser] state in
            MainActor.assumeIsolated {
                guard let self, let browser, browser === self.browser else { return }
                if case .failed = state { self.scheduleRestart() }
            }
        }
        browser.start(queue: .main)
        self.browser = browser
    }

    /// Call when the app returns to the foreground: restarts the search if it
    /// stopped and reconnects any device whose connection dropped meanwhile.
    func resume() {
        switch browser?.state {
        case nil, .failed, .cancelled: start()
        default: break
        }
        for device in devices where device.connectionState != .connected {
            device.connect()
        }
    }

    private func scheduleRestart() {
        restartTask?.cancel()
        restartTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(3))
            guard !Task.isCancelled else { return }
            self?.start()
        }
    }

    private func update(_ results: Set<NWBrowser.Result>) {
        // One entry per advertised name, even if it's seen on several network interfaces.
        var endpoints: [String: NWEndpoint] = [:]
        for result in results {
            if case .service(let name, _, _, _) = result.endpoint {
                endpoints[name] = result.endpoint
            }
        }

        var kept: [RemoteDevice] = []
        for device in devices {
            if endpoints[device.name] != nil {
                kept.append(device)
            } else {
                device.disconnect()
            }
        }
        for (name, endpoint) in endpoints where !kept.contains(where: { $0.name == name }) {
            let device = RemoteDevice(name: name, endpoint: endpoint)
            device.connect()
            kept.append(device)
        }
        devices = kept.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }
}
