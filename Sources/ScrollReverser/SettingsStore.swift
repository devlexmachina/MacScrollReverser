import Foundation
import ScrollReverserCore

/// Persists `ReversalSettings` and first-launch state in UserDefaults.
struct SettingsStore {
    private enum Key {
        // Names from version 1.0, kept so existing choices carry over.
        static let mouse = "mouseVertical"
        static let trackpad = "trackpadVertical"
        static let hasLaunchedBefore = "hasLaunchedBefore"
    }

    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        let fallback = ReversalSettings.defaults
        defaults.register(defaults: [
            Key.mouse: fallback.mouse,
            Key.trackpad: fallback.trackpad,
            Key.hasLaunchedBefore: false,
        ])
    }

    func load() -> ReversalSettings {
        ReversalSettings(
            mouse: defaults.bool(forKey: Key.mouse),
            trackpad: defaults.bool(forKey: Key.trackpad)
        )
    }

    func save(_ settings: ReversalSettings) {
        defaults.set(settings.mouse, forKey: Key.mouse)
        defaults.set(settings.trackpad, forKey: Key.trackpad)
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
