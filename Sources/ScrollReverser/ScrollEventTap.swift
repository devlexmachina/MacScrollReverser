import CoreGraphics
import Foundation
import os
import ScrollReverserCore

/// Intercepts scroll-wheel events system-wide and negates the axes that the
/// current settings ask for. Lives on the main run loop.
final class ScrollEventTap {
    private static let logger = Logger(subsystem: "ScrollReverser", category: "EventTap")

    private var machPort: CFMachPort?
    private var runLoopSource: CFRunLoopSource?
    private(set) var settings: ReversalSettings

    init(settings: ReversalSettings) {
        self.settings = settings
    }

    deinit {
        stop()
    }

    var isRunning: Bool {
        guard let machPort else { return false }
        return CGEvent.tapIsEnabled(tap: machPort)
    }

    func update(settings newSettings: ReversalSettings) {
        settings = newSettings
    }

    /// Creates the tap. Returns false when macOS refuses (no Accessibility access).
    @discardableResult
    func start() -> Bool {
        if machPort != nil { return true }

        let mask = CGEventMask(1) << CGEventMask(CGEventType.scrollWheel.rawValue)
        guard let port = CGEvent.tapCreate(
            tap: .cgSessionEventTap,
            place: .headInsertEventTap,
            options: .defaultTap,
            eventsOfInterest: mask,
            callback: scrollTapCallback,
            userInfo: Unmanaged.passUnretained(self).toOpaque()
        ) else {
            Self.logger.error("CGEvent.tapCreate failed — Accessibility permission missing?")
            return false
        }

        guard let source = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, port, 0) else {
            Self.logger.error("Could not create run loop source for event tap")
            CFMachPortInvalidate(port)
            return false
        }

        CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes)
        CGEvent.tapEnable(tap: port, enable: true)
        machPort = port
        runLoopSource = source
        Self.logger.info("Scroll event tap started")
        return true
    }

    func stop() {
        if let machPort {
            CGEvent.tapEnable(tap: machPort, enable: false)
            CFMachPortInvalidate(machPort)
        }
        if let runLoopSource {
            CFRunLoopRemoveSource(CFRunLoopGetMain(), runLoopSource, .commonModes)
        }
        if machPort != nil { Self.logger.info("Scroll event tap stopped") }
        machPort = nil
        runLoopSource = nil
    }

    fileprivate func handle(type: CGEventType, event: CGEvent) -> Unmanaged<CGEvent>? {
        switch type {
        case .tapDisabledByTimeout, .tapDisabledByUserInput:
            // macOS disables slow taps; turn ours back on immediately.
            if let machPort { CGEvent.tapEnable(tap: machPort, enable: true) }
            Self.logger.notice("Event tap was disabled by the system; re-enabled")
        case .scrollWheel:
            let traits = ScrollEventTraits(
                scrollPhase: event.getIntegerValueField(.scrollWheelEventScrollPhase),
                momentumPhase: event.getIntegerValueField(.scrollWheelEventMomentumPhase)
            )
            ScrollEventInverter.apply(ScrollPolicy.inversion(for: traits, settings: settings), to: event)
        default:
            break
        }
        return Unmanaged.passUnretained(event)
    }
}

private func scrollTapCallback(
    proxy: CGEventTapProxy,
    type: CGEventType,
    event: CGEvent,
    userInfo: UnsafeMutableRawPointer?
) -> Unmanaged<CGEvent>? {
    guard let userInfo else { return Unmanaged.passUnretained(event) }
    let tap = Unmanaged<ScrollEventTap>.fromOpaque(userInfo).takeUnretainedValue()
    return tap.handle(type: type, event: event)
}

/// Negates the delta fields of a scroll event. CGEvent is a CF object that the
/// tap API requires us to edit in place before handing it back to the system.
enum ScrollEventInverter {
    static func apply(_ inversion: AxisInversion, to event: CGEvent) {
        if inversion.vertical {
            negate(event,
                   line: .scrollWheelEventDeltaAxis1,
                   fixed: .scrollWheelEventFixedPtDeltaAxis1,
                   point: .scrollWheelEventPointDeltaAxis1)
        }
        if inversion.horizontal {
            negate(event,
                   line: .scrollWheelEventDeltaAxis2,
                   fixed: .scrollWheelEventFixedPtDeltaAxis2,
                   point: .scrollWheelEventPointDeltaAxis2)
        }
    }

    /// Order matters: writing the line delta makes CoreGraphics recompute the
    /// others, so the precise values are read first and written afterwards.
    private static func negate(_ event: CGEvent,
                               line: CGEventField,
                               fixed: CGEventField,
                               point: CGEventField) {
        let lineValue = event.getIntegerValueField(line)
        let fixedValue = event.getDoubleValueField(fixed)
        let pointValue = event.getIntegerValueField(point)
        event.setIntegerValueField(line, value: -lineValue)
        event.setDoubleValueField(fixed, value: -fixedValue)
        event.setIntegerValueField(point, value: -pointValue)
    }
}
