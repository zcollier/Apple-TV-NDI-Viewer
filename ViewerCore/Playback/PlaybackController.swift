import Foundation
import Observation

/// What's on screen. Playback can be started from the source list or from the Mac controller.
@MainActor
@Observable
final class PlaybackController {
    private(set) var currentSource: NDISource?
    private(set) var session: PlayerSession?

    var playbackState: RemotePlaybackState {
        guard let session else { return .idle }
        if session.hasVideo { return .playing }
        return session.hadVideo ? .signalLost : .connecting
    }

    func play(_ source: NDISource) {
        guard source != currentSource else { return }
        session?.stop()
        let newSession = PlayerSession()
        newSession.start(source: source, audioEnabled: Self.audioEnabled)
        session = newSession
        currentSource = source
    }

    func stop() {
        session?.stop()
        session = nil
        currentSource = nil
    }

    private static var audioEnabled: Bool {
        UserDefaults.standard.object(forKey: SettingsKey.audioEnabled) as? Bool ?? true
    }
}
