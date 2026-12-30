//
//  StatusItem.swift
//  Jumpcut
//
//  Created by Steve Cook on 4/16/22.
//

import Cocoa

class StatusItem {
    private var statusItem: NSStatusItem?
    private var visibilityObserver: NSKeyValueObservation?
    var onBlocked: ((_ afterUserAsked: Bool) -> Void)?
    private var appliedIcon: Int?
    private var appliedHidden: Bool?
    // The menu the item opens. Set before the first setVisibility().
    var menu: NSMenu?
    private var shownByUserAt: Date?

    // Hiding the status item removes the preferred position key, meaning that it's
    // restored in a different place (potentially under the notch). We keep a copy
    // of this value and put it back when restoring the status item.
    private static let autosaveName = "JumpcutStatusItem"
    private static let positionKey = "NSStatusItem Preferred Position \(autosaveName)"
    private static let savedPositionKey = "savedStatusItemPosition"

    private func savePosition() {
        let defaults = UserDefaults.standard
        if let position = defaults.object(forKey: StatusItem.positionKey) {
            defaults.set(position, forKey: StatusItem.savedPositionKey)
        }
    }

    private func restorePosition() {
        let defaults = UserDefaults.standard
        if defaults.object(forKey: StatusItem.positionKey) == nil,
           let position = defaults.object(forKey: StatusItem.savedPositionKey) {
            defaults.set(position, forKey: StatusItem.positionKey)
        }
    }

    init() {}

    func setVisibility() {
        let hidden = Settings.bool(.hideStatusItem)
        guard hidden != appliedHidden else {
            return
        }
        appliedHidden = hidden
        guard let item = statusItem else {
            restorePosition()
            makeItem(visible: !hidden)
            savePosition()
            return
        }
        if hidden {
            savePosition()
        } else {
            restorePosition()
            shownByUserAt = Date()
        }
        item.isVisible = !hidden
    }

    func updateIcon() {
        let pref = Settings.integer(.menuIcon)
        guard let button = statusItem?.button, pref != appliedIcon else {
            return
        }
        appliedIcon = pref
        if pref == 1 {
            button.image = nil
            button.title = "✄"
        } else {
            button.title = ""
            button.image = NSImage(named: NSImage.Name("scissors_bw"))
            button.image?.isTemplate = true
        }
    }

    private func makeItem(visible: Bool) {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        updateIcon()
        statusItem!.menu = menu
        statusItem!.behavior = .removalAllowed
        statusItem!.autosaveName = StatusItem.autosaveName
        // Set before observing, so that this does not count as a change.
        statusItem!.isVisible = visible
        visibilityObserver = statusItem!.observe(\.isVisible, options: [.new]) { [weak self] _, change in
            guard change.newValue == false, !Settings.bool(.hideStatusItem) else {
                return
            }
            var blocked = false
            if #available(macOS 26, *) {
                blocked = !NSEvent.modifierFlags.contains(.command)
            }
            let afterUserAsked = self?.shownByUserAt.map { Date().timeIntervalSince($0) < 2 } ?? false
            // Act after AppKit finishes the notification.
            DispatchQueue.main.async {
                if blocked {
                    self?.onBlocked?(afterUserAsked)
                } else {
                    UserDefaults.standard.set(true, forKey: SettingsPath.hideStatusItem.rawValue)
                }
            }
        }
    }

}
