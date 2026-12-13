import AppKit
import os

/// Reverts everything the app set up: login item, Accessibility entry and
/// stored preferences. The app never changes the system "Natural scrolling"
/// setting, so quitting restores macOS scroll behaviour immediately.
enum Uninstaller {
    private static let logger = Logger(subsystem: "ScrollReverser", category: "Uninstall")

    static func run(store: SettingsStore, stopTap: () -> Void) {
        let choice = Alerts.show(
            title: "Uninstall ScrollReverser?",
            message: """
            This will stop scroll reversal, remove ScrollReverser from Login Items, \
            remove its Accessibility permission, reset its preferences and move the \
            app to the Trash. Your system scroll settings are left exactly as macOS has them.
            """,
            buttons: ["Uninstall", "Cancel"],
            style: .warning
        )
        guard choice == .alertFirstButtonReturn else { return }

        stopTap()
        let bundleID = Bundle.main.bundleIdentifier ?? "io.github.alexandru2882.ScrollReverser"
        let problems = revertSystemState(bundleID: bundleID, store: store)
        moveAppToTrash { trashProblem in
            let allProblems = problems + [trashProblem].compactMap { $0 }
            reportAndQuit(problems: allProblems)
        }
    }

    private static func revertSystemState(bundleID: String, store: SettingsStore) -> [String] {
        var problems: [String] = []
        do {
            try LoginItem.setEnabled(false)
        } catch {
            logger.error("Login item removal failed: \(error.localizedDescription, privacy: .public)")
            problems.append("Login item: \(error.localizedDescription)")
        }
        if !AccessibilityPermission.reset(bundleIdentifier: bundleID) {
            problems.append("Accessibility entry: remove it manually in Privacy & Security ▸ Accessibility.")
        }
        store.resetAll(bundleIdentifier: bundleID)
        return problems
    }

    private static func moveAppToTrash(completion: @escaping (String?) -> Void) {
        let appURL = Bundle.main.bundleURL
        guard appURL.pathExtension == "app" else {
            completion("Not running from an .app bundle; nothing moved to Trash.")
            return
        }
        NSWorkspace.shared.recycle([appURL]) { _, error in
            DispatchQueue.main.async {
                completion(error.map { "Move to Trash: \($0.localizedDescription)" })
            }
        }
    }

    private static func reportAndQuit(problems: [String]) {
        let message = problems.isEmpty
            ? "ScrollReverser has been removed and all its settings reverted."
            : "Finished with some issues:\n\n" + problems.joined(separator: "\n")
        Alerts.show(title: "Uninstall complete", message: message, buttons: ["Quit"])
        NSApp.terminate(nil)
    }
}
