import Foundation

/// A video source discovered on the network.
struct NDISource: Identifiable, Hashable, Sendable {
    /// Full NDI name, in the form "MACHINE (Stream Name)".
    let name: String
    /// Address NDI reports for the source; can be empty.
    let url: String

    var id: String { name }

    /// The stream name: the part in parentheses.
    var streamName: String {
        guard let open = name.firstIndex(of: "("), name.hasSuffix(")") else { return name }
        return String(name[name.index(after: open)..<name.index(before: name.endIndex)])
    }

    /// The computer the stream comes from: the part before the parentheses.
    var machineName: String {
        guard let open = name.firstIndex(of: "(") else { return "" }
        return name[..<open].trimmingCharacters(in: .whitespaces)
    }
}

enum NDILibrary {
    /// Initializes the NDI runtime once. False if this device can't run NDI.
    static let isAvailable: Bool = NDIlib_initialize()

    static var version: String {
        guard let version = NDIlib_version() else { return "Unknown" }
        return String(cString: version)
    }
}
