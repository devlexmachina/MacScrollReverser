import AppKit
import ApplicationServices
import os

/// Accessibility (Privacy & Security ▸ Accessibility) is the only permission an
/// active scroll-event tap needs.
enum AccessibilityPermission {
    private static let logger = Logger(subsystem: "ScrollReverser", category: "Permission")

    /// Deep link straight to Privacy & Security ▸ Accessibility.
    private static let settingsURLString =
        "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility"

    static var isGranted: Bool { AXIsProcessTrusted() }

    /// Adds the app to the Accessibility list and shows the system prompt whose
    /// button opens the exact settings pane.
    static func requestWithSystemPrompt() {
        let options = ["AXTrustedCheckOptionPrompt": true] as CFDictionary
        _ = AXIsProcessTrustedWithOptions(options)
    }

    static func openSettings() {
        guard let url = URL(string: settingsURLString) else {
            logger.error("Invalid Accessibility settings URL")
            return
        }
        if !NSWorkspace.shared.open(url) {
            logger.error("Could not open System Settings at the Accessibility pane")
        }
    }

    /// Clears this app's Accessibility entry so nothing is left behind.
    static func reset(bundleIdentifier: String) -> Bool {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/tccutil")
        process.arguments = ["reset", "Accessibility", bundleIdentifier]
        do {
            try process.run()
            process.waitUntilExit()
            return process.terminationStatus == 0
        } catch {
            logger.error("tccutil failed: \(error.localizedDescription, privacy: .public)")
            return false
        }
    }
}
