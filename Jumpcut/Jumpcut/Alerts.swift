//
//  Alerts.swift
//  Jumpcut
//
//  Created by Steve Cook on 11/19/23.
//

import Cocoa

public class Alerts {

    // Shows a "Do not remind me again" checkbox.
    private static func addSuppressionButton(to alert: NSAlert) {
        alert.showsSuppressionButton = true
        alert.suppressionButton?.title = "Do not remind me again"
    }

    // Call after runModal() to disable the setting that asks for this alert
    // if the user has requested that.
    static func recordSuppression(_ alert: NSAlert, setting: SettingsPath) {
        if alert.suppressionButton?.state == .on {
            UserDefaults.standard.set(false, forKey: setting.rawValue)
        }
    }

    // At launch: ask for Accessibility permission, unless Jumpcut has it or the user
    // asked not to be reminded.
    static func checkAccessibility() {
        guard !AXIsProcessTrusted(),
              UserDefaults.standard.bool(forKey: SettingsPath.askForAccessibility.rawValue)
        else {
            return
        }
        #if DEBUG
        // Running in debug mode in Xcode doesn't seem to
        // pick up our accessibility settings. Why?
        #else
        showAccessibilityWarning()
        #endif
    }

    static func showAccessibilityWarning() {
        let alert = authorizePaste()
        if alert.runModal() == .alertFirstButtonReturn {
            open(settingsPane: "com.apple.preference.security?Privacy_Accessibility")
        }
        recordSuppression(alert, setting: .askForAccessibility)
    }

    // True while the menu bar alert is open, so that a second block does not stack another.
    private static var menuBarBlockedShown = false

    static func showMenuBarBlocked(afterUserAsked: Bool) {
        // In post-Tahoe systems, we've been blocked from showing the status item
        // due to a system preference. If the user just turned the icon on, let's
        // always tell them what happened, per the principle of least surprise.
        // Otherwise, we'll respect "Do not remind me again".
        let ask = UserDefaults.standard.bool(forKey: SettingsPath.askWhenMenuBarBlocked.rawValue)
        guard !menuBarBlockedShown, afterUserAsked || ask else {
            return
        }
        menuBarBlockedShown = true
        defer { menuBarBlockedShown = false }
        let alert = menuBarBlocked(allowSuppression: !afterUserAsked)
        if #available(macOS 14, *) {
            NSApp.activate()
        } else {
            NSApp.activate(ignoringOtherApps: true)
        }
        if alert.runModal() == .alertFirstButtonReturn {
            open(settingsPane: "com.apple.ControlCenter-Settings.extension")
        }
        recordSuppression(alert, setting: .askWhenMenuBarBlocked)
    }

    // Warn if clippings are to be saved but the save file cannot be written.
    static func checkSaveAccess(for stack: ClippingStack) {
        if !stack.skipSave && !stack.checkWriteAccess() {
            _ = saveFileWarning().runModal()
        }
    }

    private static func open(settingsPane: String) {
        if let url = URL(string: "x-apple.systempreferences:" + settingsPane) {
            NSWorkspace.shared.open(url)
        }
    }

    static func authorizePaste() -> NSAlert {
        let alert = NSAlert()
        alert.messageText = "Authorize Jumpcut to Paste"
        alert.informativeText = Constants.Alerts.accessibilityWarning
        alert.alertStyle = .informational
        alert.addButton(withTitle: "Open Accessibility")
        alert.addButton(withTitle: "Continue")
        addSuppressionButton(to: alert)
        return alert
    }

    static func clearAllWarning() -> NSAlert {
        let alert = NSAlert()
        alert.messageText = "Do you want to clear all clippings?"
        alert.informativeText = "This action cannot be undone."
        alert.alertStyle = .warning
        alert.addButton(withTitle: "OK")
        alert.addButton(withTitle: "Cancel")
        addSuppressionButton(to: alert)
        return alert
    }

    static func menuBarBlocked(allowSuppression: Bool) -> NSAlert {
        let alert = NSAlert()
        alert.messageText = "Jumpcut's menu bar icon is turned off"
        alert.informativeText = Constants.Alerts.menuBarBlockedWarning
        alert.alertStyle = .informational
        alert.addButton(withTitle: "Open System Settings")
        alert.addButton(withTitle: "Continue")
        if allowSuppression {
            addSuppressionButton(to: alert)
        }
        return alert
    }

    static func resetPreferences() -> NSAlert {
        let alert = NSAlert()
        alert.messageText = "Do you want to reset preferences?"
        alert.informativeText = "This action cannot be undone."
        alert.alertStyle = .warning
        alert.addButton(withTitle: "OK")
        alert.addButton(withTitle: "Cancel")
        return alert
    }

    static func saveFileWarning() -> NSAlert {
        let alert = NSAlert()
        alert.alertStyle = .warning
        alert.messageText = "No save access"
        alert.informativeText = Constants.Alerts.cannotSaveWarning
        alert.alertStyle = .informational
        alert.addButton(withTitle: "Continue")
        return alert
    }

}
