import AppKit

/// Small helpers for modal alerts from a menu-bar (accessory) app.
enum Alerts {
    /// Shows an alert in front of other apps; returns the clicked button.
    @discardableResult
    static func show(title: String,
                     message: String,
                     buttons: [String],
                     style: NSAlert.Style = .informational) -> NSApplication.ModalResponse {
        let alert = NSAlert()
        alert.messageText = title
        alert.informativeText = message
        alert.alertStyle = style
        buttons.forEach { alert.addButton(withTitle: $0) }
        NSApp.activate(ignoringOtherApps: true)
        return alert.runModal()
    }

    static func error(_ title: String, _ error: Error) {
        show(title: title, message: error.localizedDescription, buttons: ["OK"], style: .warning)
    }
}
