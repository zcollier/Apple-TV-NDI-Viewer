import Foundation
import Observation

/// Keeps a live, sorted list of NDI sources on the local network.
@MainActor
@Observable
final class NDIDiscovery {
    private(set) var sources: [NDISource] = []
    private(set) var isAvailable = NDILibrary.isAvailable

    @ObservationIgnored private var task: Task<Void, Never>?

    func start() {
        guard task == nil, isAvailable else { return }
        task = Task.detached(priority: .utility) { [weak self] in
            guard let finder = NDIlib_find_create_v2(nil) else { return }
            defer { NDIlib_find_destroy(finder) }

            var previous: [NDISource] = []
            while !Task.isCancelled {
                // Blocks up to one second, or returns early when the source list changes.
                _ = NDIlib_find_wait_for_sources(finder, 1000)

                var count: UInt32 = 0
                var found: [NDISource] = []
                if let list = NDIlib_find_get_current_sources(finder, &count) {
                    for i in 0..<Int(count) {
                        let entry = list[i]
                        guard let name = entry.p_ndi_name else { continue }
                        let url = entry.p_url_address.map { String(cString: $0) } ?? ""
                        found.append(NDISource(name: String(cString: name), url: url))
                    }
                }
                found.sort { $0.name.localizedStandardCompare($1.name) == .orderedAscending }

                if found != previous {
                    previous = found
                    await self?.update(found)
                }
            }
        }
    }

    func stop() {
        task?.cancel()
        task = nil
    }

    private func update(_ sources: [NDISource]) {
        self.sources = sources
    }
}
