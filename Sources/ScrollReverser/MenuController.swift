import AppKit
import ScrollReverserCore

/// Callbacks the menu fires; implemented by AppDelegate.
protocol MenuActions: AnyObject {
    func menuDidChange(settings: ReversalSettings)
    func menuDidToggleLaunchAtLogin(_ enabled: Bool)
    func menuDidRequestAccessibilitySettings()
    func menuDidRequestUninstall()
}

/// Owns the status-bar item and its menu. Rebuilds item states on open.
final class MenuController: NSObject, NSMenuDelegate {
    private enum Symbol {
        static let active = "computermouse"
        static let needsPermission = "exclamationmark.triangle"
    }

    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    private let menu = NSMenu()
    private var bubble: StatusBubble?
    private weak var actions: MenuActions?

    private let statusLine = NSMenuItem(title: "", action: nil, keyEquivalent: "")
    private let mouseVertical = NSMenuItem(title: "Reverse vertical scroll", action: nil, keyEquivalent: "")
    private let mouseHorizontal = NSMenuItem(title: "Reverse horizontal scroll", action: nil, keyEquivalent: "")
    private let trackpadVertical = NSMenuItem(title: "Reverse vertical scroll", action: nil, keyEquivalent: "")
    private let launchAtLogin = NSMenuItem(title: "Launch at login", action: nil, keyEquivalent: "")

    private var settings: ReversalSettings
    private var hasPermission = false

    init(settings: ReversalSettings, actions: MenuActions) {
        self.settings = settings
        self.actions = actions
        super.init()
        buildMenu()
        bubble = statusItem.button.map { StatusBubble(anchor: $0) }
        refresh(settings: settings, hasPermission: AccessibilityPermission.isGranted)
    }

    func refresh(settings newSettings: ReversalSettings, hasPermission granted: Bool) {
        settings = newSettings
        hasPermission = granted
        mouseVertical.state = settings.mouseVertical ? .on : .off
        mouseHorizontal.state = settings.mouseHorizontal ? .on : .off
        trackpadVertical.state = settings.trackpadVertical ? .on : .off
        launchAtLogin.state = LoginItem.isEnabled ? .on : .off
        launchAtLogin.title = LoginItem.needsApproval
            ? "Launch at login (needs approval)"
            : "Launch at login"
        statusLine.title = granted
            ? "ScrollReverser is active"
            : "⚠︎ Needs Accessibility permission"
        updateIcon()
    }

    func menuWillOpen(_ menu: NSMenu) {
        bubble?.hide()
        refresh(settings: settings, hasPermission: AccessibilityPermission.isGranted)
    }

    private func updateIcon() {
        let name = hasPermission ? Symbol.active : Symbol.needsPermission
        let image = NSImage(systemSymbolName: name, accessibilityDescription: "ScrollReverser")
        image?.isTemplate = true
        statusItem.button?.image = image
        statusItem.button?.setAccessibilityHelp(statusLine.title)
        bubble?.text = statusLine.title
    }

    private func buildMenu() {
        menu.delegate = self
        menu.autoenablesItems = false
        statusLine.isEnabled = false

        bind(mouseVertical, #selector(toggleMouseVertical))
        bind(mouseHorizontal, #selector(toggleMouseHorizontal))
        bind(trackpadVertical, #selector(toggleTrackpadVertical))
        bind(launchAtLogin, #selector(toggleLaunchAtLogin))
        [mouseVertical, mouseHorizontal, trackpadVertical].forEach { $0.indentationLevel = 1 }

        menu.addItem(statusLine)
        menu.addItem(.separator())
        menu.addItem(header("Mouse"))
        menu.addItem(mouseVertical)
        menu.addItem(mouseHorizontal)
        menu.addItem(header("Trackpad"))
        menu.addItem(trackpadVertical)
        menu.addItem(.separator())
        menu.addItem(launchAtLogin)
        menu.addItem(action("Open Accessibility Settings…", #selector(openAccessibilitySettings)))
        menu.addItem(.separator())
        menu.addItem(action("Uninstall ScrollReverser…", #selector(uninstall)))
        menu.addItem(action("Quit ScrollReverser", #selector(quit), key: "q"))

        statusItem.menu = menu
    }

    private func header(_ title: String) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: nil, keyEquivalent: "")
        item.isEnabled = false
        return item
    }

    private func action(_ title: String, _ selector: Selector, key: String = "") -> NSMenuItem {
        let item = NSMenuItem(title: title, action: selector, keyEquivalent: key)
        item.target = self
        return item
    }

    private func bind(_ item: NSMenuItem, _ selector: Selector) {
        item.action = selector
        item.target = self
    }

    private func publish(_ newSettings: ReversalSettings) {
        refresh(settings: newSettings, hasPermission: hasPermission)
        actions?.menuDidChange(settings: newSettings)
    }

    @objc private func toggleMouseVertical() {
        publish(settings.with(mouseVertical: !settings.mouseVertical))
    }

    @objc private func toggleMouseHorizontal() {
        publish(settings.with(mouseHorizontal: !settings.mouseHorizontal))
    }

    @objc private func toggleTrackpadVertical() {
        publish(settings.with(trackpadVertical: !settings.trackpadVertical))
    }

    @objc private func toggleLaunchAtLogin() {
        actions?.menuDidToggleLaunchAtLogin(launchAtLogin.state != .on)
        refresh(settings: settings, hasPermission: hasPermission)
    }

    @objc private func openAccessibilitySettings() {
        actions?.menuDidRequestAccessibilitySettings()
    }

    @objc private func uninstall() {
        actions?.menuDidRequestUninstall()
    }

    @objc private func quit() {
        NSApp.terminate(nil)
    }
}
