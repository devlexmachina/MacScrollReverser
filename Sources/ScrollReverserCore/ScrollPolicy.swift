/// The kind of device an input event came from.
public enum ScrollDevice: Equatable, Sendable {
    /// A classic wheel mouse (discrete or "smooth" wheel, no touch surface).
    case mouse
    /// A touch surface: built-in/Magic Trackpad (and Magic Mouse).
    case trackpad
}

/// The parts of an input event needed to tell which device is in use.
public enum InputEvent: Equatable, Sendable {
    /// Pointer movement; macOS marks movement that came from a touch surface.
    case pointerMoved(fromTouch: Bool)
    /// Scrolling. Touch surfaces always report a gesture or momentum phase;
    /// wheels never do, even "smooth" wheels that send continuous deltas.
    case scroll(hasGesturePhase: Bool, hasMomentumPhase: Bool)
}

/// User-facing reversal preferences.
public struct ReversalSettings: Equatable, Sendable {
    public let mouse: Bool
    public let trackpad: Bool

    public init(mouse: Bool, trackpad: Bool) {
        self.mouse = mouse
        self.trackpad = trackpad
    }

    /// Mouse reversed, trackpad left as macOS delivers it.
    public static let defaults = ReversalSettings(mouse: true, trackpad: false)

    public func with(mouse: Bool? = nil, trackpad: Bool? = nil) -> ReversalSettings {
        ReversalSettings(mouse: mouse ?? self.mouse, trackpad: trackpad ?? self.trackpad)
    }

    public func isReversed(_ device: ScrollDevice) -> Bool {
        switch device {
        case .mouse: return mouse
        case .trackpad: return trackpad
        }
    }
}

public enum ScrollPolicy {
    /// Whether natural scrolling must be on while `device` is in use, given the
    /// user's own system-wide "Natural scrolling" setting.
    public static func naturalScrolling(for device: ScrollDevice,
                                        systemSetting: Bool,
                                        settings: ReversalSettings) -> Bool {
        settings.isReversed(device) ? !systemSetting : systemSetting
    }
}

/// Works out which device is in use from the stream of input events.
public struct DeviceTracker: Sendable {
    /// Trackpad momentum counts as still running for this long after its last event.
    static let momentumTimeout = 0.15

    public private(set) var device: ScrollDevice?
    private var lastMomentum: Double?

    public init() {}

    /// Feeds one event in; returns the device now in use.
    /// `time` is in seconds on any steadily increasing clock.
    public mutating func handle(_ event: InputEvent, at time: Double) -> ScrollDevice? {
        switch event {
        case .scroll(_, hasMomentumPhase: true):
            // Leftover motion from an earlier swipe, not proof of current use.
            lastMomentum = time
        case .scroll(hasGesturePhase: true, _):
            device = .trackpad
        case .scroll:
            device = .mouse
        case .pointerMoved(fromTouch: true):
            device = .trackpad
        case .pointerMoved(fromTouch: false):
            // Switching now would turn a page that is still coasting around.
            if !isCoasting(at: time) { device = .mouse }
        }
        return device
    }

    private func isCoasting(at time: Double) -> Bool {
        guard let lastMomentum else { return false }
        return time - lastMomentum < Self.momentumTimeout
    }
}
