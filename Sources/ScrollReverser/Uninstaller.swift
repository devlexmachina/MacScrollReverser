import AppKit
import os

/// Reverts everything the app set up: scroll direction, login item and stored
/// preferences, plus the Accessibility entry that version 1.0 asked for.
enum Uninstaller {
    private static let logger = Logger(subsystem: "ScrollReverser", category: "Uninstall")

    static func run(store: SettingsStore, stopReversing: () -> Void) {
        let choice = Alerts.show(
            title: "Uninstall ScrollReverser?",
            message: """
            This will stop scroll reversal, remove ScrollReverser from Login Items, \
            reset its preferences and move the app to the Trash. Scrolling goes back to \
            your own "Natural scrolling" setting.
            """,
            buttons: ["Uninstall", "Cancel"],
            style: .warning
        )
        guard choice == .alertFirstButtonReturn else { return }

        stopReversing()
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
        removeLegacyAccessibilityEntry(bundleID: bundleID)
        store.resetAll(bundleIdentifier: bundleID)
        return problems
    }

    /// Version 1.0 needed Accessibility access; clear the entry if it is still there.
    private static func removeLegacyAccessibilityEntry(bundleID: String) {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/tccutil")
        process.arguments = ["reset", "Accessibility", bundleID]
        do {
            try process.run()
            process.waitUntilExit()
        } catch {
            logger.error("tccutil failed: \(error.localizedDescription, privacy: .public)")
        }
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
