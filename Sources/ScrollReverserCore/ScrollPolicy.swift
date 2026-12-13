/// The physical device a scroll event most likely came from.
public enum ScrollDevice: Equatable, Sendable {
    /// A classic wheel mouse (discrete or "smooth" wheel, no touch surface).
    case mouse
    /// A touch surface: built-in/Magic Trackpad (and Magic Mouse).
    case trackpad
}

/// The raw fields of a scroll event needed to classify its source.
public struct ScrollEventTraits: Equatable, Sendable {
    /// `kCGScrollWheelEventScrollPhase` (0 when not a gesture).
    public let scrollPhase: Int64
    /// `kCGScrollWheelEventMomentumPhase` (0 when no momentum).
    public let momentumPhase: Int64

    public init(scrollPhase: Int64, momentumPhase: Int64) {
        self.scrollPhase = scrollPhase
        self.momentumPhase = momentumPhase
    }
}

/// User-facing reversal preferences.
public struct ReversalSettings: Equatable, Sendable {
    public let mouseVertical: Bool
    public let mouseHorizontal: Bool
    public let trackpadVertical: Bool

    public init(mouseVertical: Bool, mouseHorizontal: Bool, trackpadVertical: Bool) {
        self.mouseVertical = mouseVertical
        self.mouseHorizontal = mouseHorizontal
        self.trackpadVertical = trackpadVertical
    }

    /// Mouse vertical reversed, everything else left as macOS delivers it,
    /// so the trackpad keeps natural scrolling.
    public static let defaults = ReversalSettings(
        mouseVertical: true,
        mouseHorizontal: false,
        trackpadVertical: false
    )

    public func with(mouseVertical: Bool? = nil,
                     mouseHorizontal: Bool? = nil,
                     trackpadVertical: Bool? = nil) -> ReversalSettings {
        ReversalSettings(
            mouseVertical: mouseVertical ?? self.mouseVertical,
            mouseHorizontal: mouseHorizontal ?? self.mouseHorizontal,
            trackpadVertical: trackpadVertical ?? self.trackpadVertical
        )
    }
}

/// Which axes of one event must be negated.
public struct AxisInversion: Equatable, Sendable {
    public let vertical: Bool
    public let horizontal: Bool

    public init(vertical: Bool, horizontal: Bool) {
        self.vertical = vertical
        self.horizontal = horizontal
    }

    public static let none = AxisInversion(vertical: false, horizontal: false)

    public var isNone: Bool { !vertical && !horizontal }
}

public enum ScrollPolicy {
    /// Touch surfaces always report a gesture or momentum phase; mouse wheels
    /// never do (even "smooth" wheels that send continuous deltas).
    public static func classify(_ traits: ScrollEventTraits) -> ScrollDevice {
        (traits.scrollPhase != 0 || traits.momentumPhase != 0) ? .trackpad : .mouse
    }

    public static func inversion(for device: ScrollDevice,
                                 settings: ReversalSettings) -> AxisInversion {
        switch device {
        case .mouse:
            return AxisInversion(vertical: settings.mouseVertical,
                                 horizontal: settings.mouseHorizontal)
        case .trackpad:
            return AxisInversion(vertical: settings.trackpadVertical,
                                 horizontal: false)
        }
    }

    public static func inversion(for traits: ScrollEventTraits,
                                 settings: ReversalSettings) -> AxisInversion {
        inversion(for: classify(traits), settings: settings)
    }
}
