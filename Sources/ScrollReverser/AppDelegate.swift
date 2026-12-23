import AppKit
import os
import ScrollReverserCore

final class AppDelegate: NSObject, NSApplicationDelegate, MenuActions {
    private static let logger = Logger(subsystem: "ScrollReverser", category: "App")

    private let store = SettingsStore()
    private var switcher: ScrollDirectionSwitcher?
    private var menu: MenuController?
    private var terminationSignals: [DispatchSourceSignal] = []

    func applicationDidFinishLaunching(_ notification: Notification) {
        let settings = store.load()
        let switcher = ScrollDirectionSwitcher(settings: settings)
        self.switcher = switcher
        menu = MenuController(settings: settings, isSupported: switcher.isSupported, actions: self)

        if !store.hasLaunchedBefore {
            store.markLaunched()
            enableLaunchAtLoginOnFirstRun()
        }
        if !switcher.isSupported {
            Self.logger.error("The live scroll direction switch is missing on this macOS version")
        }
        quitCleanlyOnSignals()
        switcher.start()
    }

    func applicationWillTerminate(_ notification: Notification) {
        switcher?.stop()
    }

    /// `kill`/`killall` skip applicationWillTerminate, which would leave the
    /// scroll direction flipped, so turn those signals into a normal quit.
    private func quitCleanlyOnSignals() {
        terminationSignals = [SIGTERM, SIGINT].map { number in
            signal(number, SIG_IGN)
            let source = DispatchSource.makeSignalSource(signal: number, queue: .main)
            source.setEventHandler { NSApp.terminate(nil) }
            source.resume()
            return source
        }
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
        switcher?.update(settings: settings)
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

    func menuDidRequestUninstall() {
        Uninstaller.run(store: store) { [weak self] in
            self?.switcher?.stop()
        }
    }
}
