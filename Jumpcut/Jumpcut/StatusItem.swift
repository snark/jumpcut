//
//  StatusItem.swift
//  Jumpcut
//
//  Created by Steve Cook on 4/16/22.
//

import Cocoa

class StatusItem {
    // Annoyingly, our shotgun approach to monitoring preference state change
    // means that we have to track what the state is supposed to be, because
    // we'll call it repeatedly on change, causing a crash in the naïve case.
    private var shown = false
    private var statusItem: NSStatusItem?
    private var visibilityObserver: NSKeyValueObservation?
    // The menuIcon value last applied, so repeated calls do nothing.
    private var appliedIcon: Int?

    func setVisibility() {
        let headless = UserDefaults.standard.value(forKey: SettingsPath.hideStatusItem.rawValue) as? Bool ?? false
        if headless && shown {
            hide()
        } else if !headless && !shown {
            show()
        }
    }

    init() {
        makeItem()
    }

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
        statusItem!.button?.sendAction(on: [
            NSEvent.EventTypeMask.leftMouseDown,
            NSEvent.EventTypeMask.rightMouseDown,
            NSEvent.EventTypeMask.otherMouseDown
        ])
        if #available(OSX 10.12, *) {
            statusItem!.behavior = .removalAllowed
            statusItem!.autosaveName = "JumpcutStatusItem"
            visibilityObserver = statusItem!.observe(\.isVisible, options: [.old, .new]) { _, change in
                if !change.newValue! {
                    UserDefaults.standard.set(true, forKey: SettingsPath.hideStatusItem.rawValue)
                    self.hide()
                }
            }
        }
    }

    public func hide() {
        shown = false
        guard statusItem != nil else {
            return
        }
        if #available(OSX 10.12, *) {
            if !statusItem!.isVisible {
                return
            }
            statusItem!.isVisible = false
        } else {
            NSStatusBar.system.removeStatusItem(statusItem!)
            visibilityObserver = nil
            statusItem = nil
        }
    }

    func show() {
        /*
         * Trickier logic; if we're pre-10.12 we *should* have a nil
         * statusItem.
         */
        shown = true
        if #available(OSX 10.12, *) {
            guard statusItem != nil else {
                return
            }
            if statusItem!.isVisible {
                return
            }
            statusItem!.isVisible = true
        } else {
            guard statusItem == nil else {
                return
            }
            makeItem()
        }
    }

    func setHighlight(state: Bool) {
        self.statusItem?.button?.highlight(state)
    }

}
