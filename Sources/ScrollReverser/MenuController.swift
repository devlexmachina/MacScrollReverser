import AppKit
import ScrollReverserCore

/// Callbacks the menu fires; implemented by AppDelegate.
protocol MenuActions: AnyObject {
    func menuDidChange(settings: ReversalSettings)
    func menuDidToggleLaunchAtLogin(_ enabled: Bool)
    func menuDidRequestUninstall()
}

/// Owns the status-bar item and its menu. Rebuilds item states on open.
final class MenuController: NSObject, NSMenuDelegate {
    private enum Symbol {
        static let active = "computermouse"
        static let unsupported = "exclamationmark.triangle"
    }

    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    private let menu = NSMenu()
    private var bubble: StatusBubble?
    private weak var actions: MenuActions?

    private let statusLine = NSMenuItem(title: "", action: nil, keyEquivalent: "")
    private let reverseMouse = NSMenuItem(title: "Reverse mouse scrolling", action: nil, keyEquivalent: "")
    private let reverseTrackpad = NSMenuItem(title: "Reverse trackpad scrolling", action: nil, keyEquivalent: "")
    private let launchAtLogin = NSMenuItem(title: "Launch at login", action: nil, keyEquivalent: "")

    private var settings: ReversalSettings
    private let isSupported: Bool

    init(settings: ReversalSettings, isSupported: Bool, actions: MenuActions) {
        self.settings = settings
        self.isSupported = isSupported
        self.actions = actions
        super.init()
        buildMenu()
        bubble = statusItem.button.map { StatusBubble(anchor: $0) }
        refresh()
    }

    private func refresh() {
        reverseMouse.state = settings.mouse ? .on : .off
        reverseTrackpad.state = settings.trackpad ? .on : .off
        launchAtLogin.state = LoginItem.isEnabled ? .on : .off
        launchAtLogin.title = LoginItem.needsApproval
            ? "Launch at login (needs approval)"
            : "Launch at login"
        statusLine.title = isSupported
            ? "ScrollReverser is active"
            : "⚠︎ Not supported on this version of macOS"
        updateIcon()
    }

    func menuWillOpen(_ menu: NSMenu) {
        bubble?.hide()
        refresh()
    }

    private func updateIcon() {
        let name = isSupported ? Symbol.active : Symbol.unsupported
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

        bind(reverseMouse, #selector(toggleMouse))
        bind(reverseTrackpad, #selector(toggleTrackpad))
        bind(launchAtLogin, #selector(toggleLaunchAtLogin))

        menu.addItem(statusLine)
        menu.addItem(.separator())
        menu.addItem(reverseMouse)
        menu.addItem(reverseTrackpad)
        menu.addItem(.separator())
        menu.addItem(launchAtLogin)
        menu.addItem(.separator())
        menu.addItem(action("Uninstall ScrollReverser…", #selector(uninstall)))
        menu.addItem(action("Quit ScrollReverser", #selector(quit), key: "q"))

        statusItem.menu = menu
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
        settings = newSettings
        refresh()
        actions?.menuDidChange(settings: newSettings)
    }

    @objc private func toggleMouse() {
        publish(settings.with(mouse: !settings.mouse))
    }

    @objc private func toggleTrackpad() {
        publish(settings.with(trackpad: !settings.trackpad))
    }

    @objc private func toggleLaunchAtLogin() {
        actions?.menuDidToggleLaunchAtLogin(launchAtLogin.state != .on)
        refresh()
    }

    @objc private func uninstall() {
        actions?.menuDidRequestUninstall()
    }

    @objc private func quit() {
        NSApp.terminate(nil)
    }
}
