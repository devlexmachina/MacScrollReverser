import AppKit
import os
import ScrollReverserCore

/// Reverses scrolling per device without any privacy permission.
///
/// Editing other apps' scroll events needs Accessibility access, which macOS
/// presents as full control of the Mac. Instead, this watches which device is
/// in use and flips macOS's own live scroll direction to match. Watching mouse
/// events (never keys) with a global monitor needs no permission.
///
/// Only the live direction changes. The user's saved "Natural scrolling"
/// setting is read, never written, and is put back in effect by `stop()`.
final class ScrollDirectionSwitcher {
    private static let logger = Logger(subsystem: "ScrollReverser", category: "Direction")
    /// Posted by System Settings when the user changes "Natural scrolling".
    private static let systemSettingChanged =
        Notification.Name("SwipeScrollDirectionDidChangeNotification")

    private let direction = LiveScrollDirection()
    private var settings: ReversalSettings
    private var tracker = DeviceTracker()
    private var monitor: Any?
    /// The live direction we last asked for; nil when it may have changed.
    private var applied: Bool?

    init(settings: ReversalSettings) {
        self.settings = settings
    }

    /// False when this macOS version lacks the function we rely on.
    var isSupported: Bool { direction != nil }

    func start() {
        guard isSupported, monitor == nil else { return }
        monitor = NSEvent.addGlobalMonitorForEvents(
            matching: [.scrollWheel, .mouseMoved, .leftMouseDragged]
        ) { [weak self] event in
            self?.handle(event)
        }
        DistributedNotificationCenter.default().addObserver(
            self,
            selector: #selector(systemSettingDidChange),
            name: Self.systemSettingChanged,
            object: nil,
            suspensionBehavior: .deliverImmediately
        )
        Self.logger.info("Watching for device changes")
    }

    /// Stops switching and puts the user's own system setting back in effect.
    func stop() {
        guard let monitor else { return }
        NSEvent.removeMonitor(monitor)
        self.monitor = nil
        DistributedNotificationCenter.default().removeObserver(self)
        direction?.set(natural: Self.systemSetting)
        applied = nil
    }

    func update(settings newSettings: ReversalSettings) {
        settings = newSettings
        apply()
    }

    private func handle(_ event: NSEvent) {
        let previous = tracker.device
        guard let input = InputEvent(event) else { return }
        let device = tracker.handle(input, at: event.timestamp)

        // Something else (System Settings, a new login session) may have set the
        // direction, so scroll events double as a check on what is in effect.
        if event.type == .scrollWheel, let applied, event.isDirectionInvertedFromDevice != applied {
            self.applied = nil
        }
        if device != previous || applied == nil { apply() }
    }

    private func apply() {
        guard monitor != nil, let direction, let device = tracker.device else { return }
        let natural = ScrollPolicy.naturalScrolling(
            for: device, systemSetting: Self.systemSetting, settings: settings
        )
        guard natural != applied else { return }
        if direction.set(natural: natural) {
            applied = natural
            Self.logger.info("In use: \(String(describing: device), privacy: .public), natural scrolling \(natural ? "on" : "off", privacy: .public)")
        } else {
            Self.logger.error("Could not change the scroll direction")
        }
    }

    @objc private func systemSettingDidChange() {
        applied = nil
        apply()
    }

    /// The user's saved "Natural scrolling" setting; on when never changed.
    private static var systemSetting: Bool {
        let value = CFPreferencesCopyAppValue(
            "com.apple.swipescrolldirection" as CFString, kCFPreferencesAnyApplication
        )
        return (value as? Bool) ?? true
    }
}

private extension InputEvent {
    init?(_ event: NSEvent) {
        switch event.type {
        case .scrollWheel:
            self = .scroll(hasGesturePhase: !event.phase.isEmpty,
                           hasMomentumPhase: !event.momentumPhase.isEmpty)
        case .mouseMoved, .leftMouseDragged:
            self = .pointerMoved(fromTouch: event.subtype == .touch)
        default:
            return nil
        }
    }
}

/// macOS's live natural-scrolling switch, the one System Settings uses. It has
/// no public API, so it is looked up at run time and may be missing.
private struct LiveScrollDirection {
    private typealias MainConnection = @convention(c) () -> Int32
    private typealias SetDirection = @convention(c) (Int32, Bool) -> Int32

    private let connection: Int32
    private let setDirection: SetDirection

    init?() {
        let path = "/System/Library/PrivateFrameworks/SkyLight.framework/SkyLight"
        guard let library = dlopen(path, RTLD_LAZY),
              let connectionSymbol = dlsym(library, "SLSMainConnectionID"),
              let setSymbol = dlsym(library, "SLSSetSwipeScrollDirection")
        else { return nil }
        connection = unsafeBitCast(connectionSymbol, to: MainConnection.self)()
        setDirection = unsafeBitCast(setSymbol, to: SetDirection.self)
    }

    @discardableResult
    func set(natural: Bool) -> Bool {
        setDirection(connection, natural) == 0
    }
}
