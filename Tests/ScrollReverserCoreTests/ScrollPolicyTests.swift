import Testing
@testable import ScrollReverserCore

struct ScrollPolicyTests {
    private let wheel = ScrollEventTraits(scrollPhase: 0, momentumPhase: 0)
    private let gesture = ScrollEventTraits(scrollPhase: 2, momentumPhase: 0)
    private let momentum = ScrollEventTraits(scrollPhase: 0, momentumPhase: 1)

    @Test("Phaseless event is a mouse wheel")
    func classifiesPhaselessEventAsMouse() {
        #expect(ScrollPolicy.classify(wheel) == .mouse)
    }

    @Test("Any gesture or momentum phase means trackpad",
          arguments: [(1, 0), (2, 0), (4, 0), (8, 0), (128, 0), (0, 1), (0, 2), (0, 3)])
    func classifiesPhasedEventsAsTrackpad(scrollPhase: Int64, momentumPhase: Int64) {
        let traits = ScrollEventTraits(scrollPhase: scrollPhase, momentumPhase: momentumPhase)
        #expect(ScrollPolicy.classify(traits) == .trackpad)
    }

    @Test("Defaults reverse only the mouse's vertical axis")
    func defaultsReverseOnlyMouseVertical() {
        let settings = ReversalSettings.defaults
        #expect(ScrollPolicy.inversion(for: wheel, settings: settings)
                == AxisInversion(vertical: true, horizontal: false))
        #expect(ScrollPolicy.inversion(for: gesture, settings: settings).isNone)
        #expect(ScrollPolicy.inversion(for: momentum, settings: settings).isNone)
    }

    @Test("Mouse horizontal is independent of mouse vertical")
    func mouseHorizontalIsIndependent() {
        let settings = ReversalSettings.defaults.with(mouseVertical: false, mouseHorizontal: true)
        #expect(ScrollPolicy.inversion(for: .mouse, settings: settings)
                == AxisInversion(vertical: false, horizontal: true))
    }

    @Test("Trackpad option never touches the horizontal axis")
    func trackpadVerticalNeverTouchesHorizontal() {
        let settings = ReversalSettings(mouseVertical: false, mouseHorizontal: true, trackpadVertical: true)
        #expect(ScrollPolicy.inversion(for: .trackpad, settings: settings)
                == AxisInversion(vertical: true, horizontal: false))
    }

    @Test("Everything off means no inversion for any device")
    func allOffMeansNoInversion() {
        let settings = ReversalSettings(mouseVertical: false, mouseHorizontal: false, trackpadVertical: false)
        #expect(ScrollPolicy.inversion(for: .mouse, settings: settings).isNone)
        #expect(ScrollPolicy.inversion(for: .trackpad, settings: settings).isNone)
    }

    @Test("with(...) returns a new value and leaves the original unchanged")
    func withReturnsNewValueAndKeepsOriginal() {
        let original = ReversalSettings.defaults
        let changed = original.with(trackpadVertical: true)
        #expect(!original.trackpadVertical)
        #expect(changed.trackpadVertical)
        #expect(changed.mouseVertical == original.mouseVertical)
        #expect(changed.mouseHorizontal == original.mouseHorizontal)
    }
}
