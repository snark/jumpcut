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
    private var launchVisibilityApplied = false
    var onBlocked: ((_ afterUserAsked: Bool) -> Void)?
    // The menuIcon value last applied, so repeated calls do nothing.
    private var appliedIcon: Int?

    func setVisibility() {
        if UserDefaults.standard.bool(forKey: SettingsPath.hideStatusItem.rawValue) {
            hide()
        } else {
            show()
        }
        launchVisibilityApplied = true
    }

    // The item is made by setVisibility(), so a hidden icon never appears at launch.
    init() {}

    public func displayMenu(_ activeMenu: NSMenu) {
        guard statusItem != nil else {
            return
        }
        statusItem!.highlightMode = true // Highlight bodge: Stop the highlight flicker (see async call below).
        statusItem!.button?.isHighlighted = true
        statusItem!.menu = activeMenu
        statusItem!.popUpMenu(activeMenu)
        statusItem!.menu = nil // Otherwise clicks won't be processed again
    }

    func updateIcon() {
        let pref = UserDefaults.standard.integer(forKey: SettingsPath.menuIcon.rawValue)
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

    private func makeItem() {
        let delegate = (NSApplication.shared.delegate as? AppDelegate)!
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        updateIcon()
        statusItem!.button?.action = #selector(delegate.statusItemClicked(sender:))
        // Left clicks act on mouse-down; right and other clicks on mouse-up. Acting on
        // right mouse-down needs two right clicks to open the menu.
        statusItem!.button?.sendAction(on: [
            NSEvent.EventTypeMask.leftMouseDown,
            NSEvent.EventTypeMask.rightMouseUp,
            NSEvent.EventTypeMask.otherMouseUp
        ])
        statusItem!.behavior = .removalAllowed
        // The autosave name keeps the icon's position when the item is made again.
        statusItem!.autosaveName = "JumpcutStatusItem"
        statusItem!.isVisible = true
        let afterUserAsked = launchVisibilityApplied
        visibilityObserver = statusItem!.observe(\.isVisible, options: [.new]) { [weak self] _, change in
            guard change.newValue == false else {
                return
            }
            // The below is to handle setting our user preference if the user has
            // removed the status item from the menu bar with Command-drag. This
            // is potentially vulnerable to false positives, but that's probably
            // an acceptable tradeoff.
            var blocked = false
            if #available(macOS 26, *) {
                blocked = !NSEvent.modifierFlags.contains(.command)
            }
            // Act after AppKit finishes the notification.
            DispatchQueue.main.async {
                if blocked {
                    self?.onBlocked?(afterUserAsked)
                } else {
                    UserDefaults.standard.set(true, forKey: SettingsPath.hideStatusItem.rawValue)
                    self?.hide()
                }
            }
        }
    }

    public func hide() {
        guard let item = statusItem else {
            return
        }
        visibilityObserver = nil
        NSStatusBar.system.removeStatusItem(item)
        statusItem = nil
        appliedIcon = nil
    }

    func show() {
        guard statusItem == nil else {
            return
        }
        makeItem()
    }

    func setHighlight(state: Bool) {
        self.statusItem?.button?.highlight(state)
    }

}
