import Testing
@testable import ScrollReverserCore

struct ScrollPolicyTests {
    @Test("Only a reversed device gets the opposite of the system setting",
          arguments: [true, false])
    func reversesRelativeToSystemSetting(systemSetting: Bool) {
        func natural(_ device: ScrollDevice, _ settings: ReversalSettings) -> Bool {
            ScrollPolicy.naturalScrolling(for: device, systemSetting: systemSetting, settings: settings)
        }
        #expect(natural(.mouse, .defaults) == !systemSetting)
        #expect(natural(.trackpad, .defaults) == systemSetting)

        let swapped = ReversalSettings(mouse: false, trackpad: true)
        #expect(natural(.mouse, swapped) == systemSetting)
        #expect(natural(.trackpad, swapped) == !systemSetting)
    }

    @Test("with(...) returns a new value and leaves the original unchanged")
    func withReturnsNewValueAndKeepsOriginal() {
        let original = ReversalSettings.defaults
        let changed = original.with(trackpad: true)
        #expect(original == ReversalSettings(mouse: true, trackpad: false))
        #expect(changed == ReversalSettings(mouse: true, trackpad: true))
    }
}

struct DeviceTrackerTests {
    private let wheel = InputEvent.scroll(hasGesturePhase: false, hasMomentumPhase: false)
    private let gesture = InputEvent.scroll(hasGesturePhase: true, hasMomentumPhase: false)
    private let momentum = InputEvent.scroll(hasGesturePhase: false, hasMomentumPhase: true)

    @Test("Nothing is assumed before the first event")
    func startsUnknown() {
        #expect(DeviceTracker().device == nil)
    }

    @Test("Moving the pointer is enough to identify the device")
    func movementIdentifiesDevice() {
        var tracker = DeviceTracker()
        #expect(tracker.handle(.pointerMoved(fromTouch: false), at: 0) == .mouse)
        #expect(tracker.handle(.pointerMoved(fromTouch: true), at: 1) == .trackpad)
    }

    @Test("Scrolling identifies the device without any movement")
    func scrollingIdentifiesDevice() {
        var tracker = DeviceTracker()
        #expect(tracker.handle(wheel, at: 0) == .mouse)
        #expect(tracker.handle(gesture, at: 1) == .trackpad)
        #expect(tracker.handle(wheel, at: 2) == .mouse)
    }

    @Test("Coasting momentum never changes the device")
    func momentumIsNotUse() {
        var tracker = DeviceTracker()
        _ = tracker.handle(wheel, at: 0)
        #expect(tracker.handle(momentum, at: 1) == .mouse)
    }

    @Test("Moving the mouse waits for trackpad momentum to finish")
    func mouseMovementWaitsForMomentum() {
        var tracker = DeviceTracker()
        _ = tracker.handle(gesture, at: 0)
        _ = tracker.handle(momentum, at: 0.1)
        #expect(tracker.handle(.pointerMoved(fromTouch: false), at: 0.11) == .trackpad)
        #expect(tracker.handle(.pointerMoved(fromTouch: false), at: 0.5) == .mouse)
    }

    @Test("Turning the wheel switches at once, even during momentum")
    func wheelInterruptsMomentum() {
        var tracker = DeviceTracker()
        _ = tracker.handle(gesture, at: 0)
        _ = tracker.handle(momentum, at: 0.1)
        #expect(tracker.handle(wheel, at: 0.11) == .mouse)
    }
}
