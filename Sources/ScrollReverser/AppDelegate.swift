import AppKit
import os
import ScrollReverserCore

final class AppDelegate: NSObject, NSApplicationDelegate, MenuActions {
    private static let logger = Logger(subsystem: "ScrollReverser", category: "App")
    /// How often to re-check Accessibility (grant or revoke can happen any time).
    private static let permissionPollInterval: TimeInterval = 1.5

    private let store = SettingsStore()
    private var tap: ScrollEventTap?
    private var menu: MenuController?
    private var permissionTimer: Timer?
    private var lastKnownPermission: Bool?

    func applicationDidFinishLaunching(_ notification: Notification) {
        let settings = store.load()
        tap = ScrollEventTap(settings: settings)
        menu = MenuController(settings: settings, actions: self)

        let isFirstLaunch = !store.hasLaunchedBefore
        if isFirstLaunch {
            store.markLaunched()
            enableLaunchAtLoginOnFirstRun()
        }

        if !AccessibilityPermission.isGranted {
            if !isFirstLaunch { clearStaleAccessibilityEntry() }
            askForAccessibility(isFirstLaunch: isFirstLaunch)
        }
        syncPermissionState()
        startPermissionPolling()
    }

    func applicationWillTerminate(_ notification: Notification) {
        permissionTimer?.invalidate()
        tap?.stop()
    }

    // MARK: - Permission

    private func startPermissionPolling() {
        permissionTimer = Timer.scheduledTimer(
            timeInterval: Self.permissionPollInterval,
            target: self,
            selector: #selector(syncPermissionState),
            userInfo: nil,
            repeats: true
        )
    }

    /// Starts the tap once allowed; stops it if access is revoked so input
    /// never stalls behind a dead tap.
    @objc private func syncPermissionState() {
        let granted = AccessibilityPermission.isGranted
        if granted {
            if tap?.start() == false {
                Self.logger.error("Permission granted but tap could not start")
            }
        } else {
            tap?.stop()
        }
        if granted != lastKnownPermission {
            Self.logger.info("Accessibility permission: \(granted ? "granted" : "missing", privacy: .public)")
            lastKnownPermission = granted
            menu?.refresh(settings: store.load(), hasPermission: granted)
        }
    }

    /// An updated (re-signed) app no longer matches the Accessibility entry
    /// granted to the previous build: System Settings shows it ON but macOS
    /// refuses it. Dropping the stale entry lets the prompt add a fresh one.
    private func clearStaleAccessibilityEntry() {
        guard let bundleID = Bundle.main.bundleIdentifier else { return }
        if !AccessibilityPermission.reset(bundleIdentifier: bundleID) {
            Self.logger.error("Could not reset stale Accessibility entry")
        }
    }

    private func askForAccessibility(isFirstLaunch: Bool) {
        let title = isFirstLaunch ? "Welcome to ScrollReverser" : "ScrollReverser needs permission"
        let choice = Alerts.show(
            title: title,
            message: """
            To reverse mouse scrolling while keeping your trackpad natural, \
            ScrollReverser needs Accessibility access.

            Click Continue, then in System Settings ▸ Privacy & Security ▸ Accessibility \
            turn ScrollReverser ON. It starts working right away — no restart needed.
            """,
            buttons: ["Continue", "Later"]
        )
        guard choice == .alertFirstButtonReturn else { return }
        AccessibilityPermission.requestWithSystemPrompt()
        AccessibilityPermission.openSettings()
    }

    // MARK: - Launch at login

    private func enableLaunchAtLoginOnFirstRun() {
        do {
            try LoginItem.setEnabled(true)
        } catch {
            Self.logger.error("Could not enable launch at login: \(error.localizedDescription, privacy: .public)")
        }
    }

    // MARK: - MenuActions

    func menuDidChange(settings: ReversalSettings) {
        store.save(settings)
        tap?.update(settings: settings)
    }

    func menuDidToggleLaunchAtLogin(_ enabled: Bool) {
        // Switched off by the user in Login Items: only they can re-allow it.
        if enabled && LoginItem.needsApproval {
            showLoginItemApprovalHelp()
            return
        }
        do {
            try LoginItem.setEnabled(enabled)
            if enabled && LoginItem.needsApproval { showLoginItemApprovalHelp() }
        } catch {
            if LoginItem.needsApproval {
                showLoginItemApprovalHelp()
            } else {
                Alerts.error("Could not change Launch at login", error)
            }
        }
    }

    private func showLoginItemApprovalHelp() {
        Alerts.show(
            title: "Allow ScrollReverser in Login Items",
            message: """
            ScrollReverser is switched off in System Settings ▸ General ▸ Login Items. \
            Turn it on under "Allow in the Background" to launch it at login.
            """,
            buttons: ["Open Login Items"]
        )
        LoginItem.openLoginItemsSettings()
    }

    func menuDidRequestAccessibilitySettings() {
        if !AccessibilityPermission.isGranted {
            AccessibilityPermission.requestWithSystemPrompt()
        }
        AccessibilityPermission.openSettings()
    }

    func menuDidRequestUninstall() {
        Uninstaller.run(store: store) { [weak self] in
            self?.permissionTimer?.invalidate()
            self?.tap?.stop()
        }
    }
}
