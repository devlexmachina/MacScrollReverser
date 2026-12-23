import AppKit

/// Hover bubble for the menu-bar icon. Replaces the native tooltip, whose
/// position and lifetime AppKit controls: in the menu bar it can drift away
/// from the icon and stay up when the mouse-exit event never arrives.
///
/// This one is always placed under the icon and always closes after
/// `visibleDuration`, whether or not the mouse is seen leaving.
final class StatusBubble: NSResponder {
    static let hoverDelay: TimeInterval = 0.6
    static let visibleDuration: TimeInterval = 10

    private static let padding = NSSize(width: 8, height: 4)
    private static let gapBelowIcon: CGFloat = 4

    var text: String {
        didSet {
            guard text != oldValue else { return }
            label.stringValue = text
            if panel.isVisible { layoutPanel() }
        }
    }

    private weak var anchor: NSView?
    private let label = NSTextField(labelWithString: "")
    private let panel: NSPanel
    /// Pending "show" while hovering, then pending "hide" while visible.
    private var timer: Timer?

    init(anchor: NSView, text: String = "") {
        self.anchor = anchor
        self.text = text
        panel = NSPanel(contentRect: .zero,
                        styleMask: [.borderless, .nonactivatingPanel],
                        backing: .buffered,
                        defer: true)
        super.init()
        label.stringValue = text
        configurePanel()
        anchor.addTrackingArea(NSTrackingArea(
            rect: .zero,
            options: [.mouseEnteredAndExited, .activeAlways, .inVisibleRect],
            owner: self
        ))
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not supported")
    }

    override func mouseEntered(with event: NSEvent) {
        guard !panel.isVisible else { return }
        schedule(after: Self.hoverDelay) { $0.show() }
    }

    override func mouseExited(with event: NSEvent) {
        hide()
    }

    /// Closes the bubble and cancels one that is about to appear.
    func hide() {
        timer?.invalidate()
        timer = nil
        panel.orderOut(nil)
    }

    private func show() {
        guard !text.isEmpty, layoutPanel() else { return }
        panel.orderFrontRegardless()
        schedule(after: Self.visibleDuration) { $0.hide() }
    }

    /// Uses the common run loop modes so the bubble still closes on time while
    /// a menu or modal alert is open.
    private func schedule(after delay: TimeInterval, _ action: @escaping (StatusBubble) -> Void) {
        timer?.invalidate()
        let newTimer = Timer(timeInterval: delay, repeats: false) { [weak self] _ in
            guard let self else { return }
            action(self)
        }
        RunLoop.main.add(newTimer, forMode: .common)
        timer = newTimer
    }

    private func configurePanel() {
        label.font = .toolTipsFont(ofSize: NSFont.smallSystemFontSize)

        let background = NSVisualEffectView()
        background.material = .toolTip
        background.state = .active
        background.wantsLayer = true
        background.layer?.cornerRadius = 5
        background.layer?.masksToBounds = true
        background.addSubview(label)

        panel.contentView = background
        panel.level = .popUpMenu
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.ignoresMouseEvents = true
        panel.hidesOnDeactivate = false
        panel.isReleasedWhenClosed = false
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]
    }

    /// Centers the panel under the icon, kept inside that screen's edges.
    /// Returns false when the icon is not on screen.
    @discardableResult
    private func layoutPanel() -> Bool {
        guard let anchor, let window = anchor.window, let screen = window.screen else { return false }
        let icon = window.convertToScreen(anchor.convert(anchor.bounds, to: nil))

        label.sizeToFit()
        label.setFrameOrigin(NSPoint(x: Self.padding.width, y: Self.padding.height))
        let size = NSSize(width: ceil(label.frame.width) + 2 * Self.padding.width,
                          height: ceil(label.frame.height) + 2 * Self.padding.height)
        let minX = screen.frame.minX + Self.gapBelowIcon
        let maxX = screen.frame.maxX - Self.gapBelowIcon - size.width
        let origin = NSPoint(x: max(minX, min(icon.midX - size.width / 2, maxX)),
                             y: icon.minY - Self.gapBelowIcon - size.height)
        panel.setFrame(NSRect(origin: origin, size: size), display: true)
        return true
    }
}
