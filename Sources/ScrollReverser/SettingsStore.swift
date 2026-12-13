import Foundation
import ScrollReverserCore

/// Persists `ReversalSettings` and first-launch state in UserDefaults.
struct SettingsStore {
    private enum Key {
        static let mouseVertical = "mouseVertical"
        static let mouseHorizontal = "mouseHorizontal"
        static let trackpadVertical = "trackpadVertical"
        static let hasLaunchedBefore = "hasLaunchedBefore"
    }

    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        let fallback = ReversalSettings.defaults
        defaults.register(defaults: [
            Key.mouseVertical: fallback.mouseVertical,
            Key.mouseHorizontal: fallback.mouseHorizontal,
            Key.trackpadVertical: fallback.trackpadVertical,
            Key.hasLaunchedBefore: false,
        ])
    }

    func load() -> ReversalSettings {
        ReversalSettings(
            mouseVertical: defaults.bool(forKey: Key.mouseVertical),
            mouseHorizontal: defaults.bool(forKey: Key.mouseHorizontal),
            trackpadVertical: defaults.bool(forKey: Key.trackpadVertical)
        )
    }

    func save(_ settings: ReversalSettings) {
        defaults.set(settings.mouseVertical, forKey: Key.mouseVertical)
        defaults.set(settings.mouseHorizontal, forKey: Key.mouseHorizontal)
        defaults.set(settings.trackpadVertical, forKey: Key.trackpadVertical)
    }

    var hasLaunchedBefore: Bool { defaults.bool(forKey: Key.hasLaunchedBefore) }

    func markLaunched() {
        defaults.set(true, forKey: Key.hasLaunchedBefore)
    }

    /// Drops every preference this app stored (used by Uninstall).
    func resetAll(bundleIdentifier: String) {
        defaults.removePersistentDomain(forName: bundleIdentifier)
        defaults.synchronize()
    }
}
