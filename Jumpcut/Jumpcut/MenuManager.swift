//
//  MenuManager.swift
//  Jumpcut
//
//  Created by Steve Cook on 2/5/22.
//

import Cocoa

public class MenuManager {
    public let statusMenu = NSMenu()
    weak private var delegate: AppDelegate?
    private var stack: ClippingStack?
    private var showingAlternate = false

    // The event that opened the menu; nil if it was not opened by a click.
    public var triggerEvent: NSEvent?

    init() {
        delegate = AppDelegate.shared
        statusMenu.delegate = delegate
    }

    // A right click, or a Control-click (the Mac's right click on a one-button mouse).
    private static func isRightClick(_ event: NSEvent) -> Bool {
        return event.type == .rightMouseDown
            || (event.type == .leftMouseDown && event.modifierFlags.contains(.control))
    }

    // Does this click ask for the alternate menu?
    private func wantsAlternate(_ event: NSEvent) -> Bool {
        switch MenuBehaviorFlags(rawValue: Settings.string(.menuBehaviorFlags) ?? "") ?? .none {
        case .rightAlt, .rightAltShiftToggle:
            return MenuManager.isRightClick(event)
        case .shiftAlt, .shiftAltRightToggle:
            return event.modifierFlags.contains(.shift)
        case .none:
            return false
        }
    }

    // Does this click toggle paste in the standard menu?
    private func checkToggle() -> Bool {
        guard let event = triggerEvent else {
            return false
        }
        switch MenuBehaviorFlags(rawValue: Settings.string(.menuBehaviorFlags) ?? "") ?? .none {
        case .rightAltShiftToggle:
            return event.modifierFlags.contains(.shift)
        case .shiftAltRightToggle:
            return MenuManager.isRightClick(event)
        default:
            return false
        }
    }

    // Called from menuNeedsUpdate(_:), with the event that is opening the menu.
    public func prepareToOpen(with event: NSEvent?) {
        let isClick = event.map { [.leftMouseDown, .rightMouseDown, .otherMouseDown].contains($0.type) } ?? false
        triggerEvent = isClick ? event : nil
        showingAlternate = triggerEvent.map(wantsAlternate) ?? false
        fillMenu()
    }

    public func shouldSelectionPaste() -> Bool {
        var paste = Settings.bool(.menuSelectionPastes)
        if checkToggle() {
            paste = !paste
        }
        return paste
    }

    private func standardItem(forClipping clipping: Clipping) -> NSMenuItem {
        let standardItem = NSMenuItem(
            title: clipping.shortenedText,
            action: #selector(self.delegate!.interactions!.menuSelection(sender:)),
            keyEquivalent: ""
        )
        standardItem.target = delegate!.interactions!
        return standardItem
    }

    private func altItem(forClipping clipping: Clipping, pasteEnabled: Bool) -> NSMenuItem {
        let altItem = NSMenuItem(
            title: clipping.shortenedText,
            action: nil,
            keyEquivalent: ""
        )
        let submenu = NSMenu()
        altItem.submenu = submenu
        let placeItem = NSMenuItem(
            title: "Copy to pasteboard",
            action: #selector(self.delegate!.interactions!.menuPlace(sender:)),
            keyEquivalent: ""
        )
        let pasteItem = NSMenuItem(
            title: "Paste",
            action: #selector(self.delegate!.interactions!.menuPaste(sender:)),
            keyEquivalent: ""
        )
        pasteItem.isEnabled = pasteEnabled
        let deleteItem = NSMenuItem(
            title: "Delete item",
            action: #selector(self.delegate!.interactions!.menuDelete(sender:)),
            keyEquivalent: ""
        )
        for item in [placeItem, pasteItem, deleteItem] {
            item.target = delegate!.interactions!
            submenu.addItem(item)
        }
        return altItem
    }

    public func rebuild(stack: ClippingStack) {
        self.stack = stack
        fillMenu()
    }

    private func fillMenu() {
        statusMenu.removeAllItems()
        if let stack, !stack.isEmpty() {
            let clippings = stack.firstItems(n: Settings.integer(.displayNum))
            // No need to call this N times
            let pasteEnabled = AXIsProcessTrusted()
            for clipping in clippings {
                statusMenu.addItem(showingAlternate
                    ? altItem(forClipping: clipping, pasteEnabled: pasteEnabled)
                    : standardItem(forClipping: clipping))
            }
        } else {
            statusMenu.addItem(withTitle: "<None>", action: nil, keyEquivalent: "")
            statusMenu.item(at: 0)!.isEnabled = false
        }
        addFixedMenuItems(menu: statusMenu)
    }

    func addFixedMenuItems(menu: NSMenu) {
        // Shared between alt and standard menus: Clear All, About,
        // Preferences, and Quit
        let appName = ProcessInfo.processInfo.processName
        menu.addItem(NSMenuItem.separator())
        let clear = NSMenuItem(
            title: "Clear All",
            action: #selector(self.delegate!.interactions!.clearAll(sender:)),
            keyEquivalent: ""
        )
        clear.target = delegate!.interactions!
        menu.addItem(clear)
        menu.addItem(
            NSMenuItem(
                title: "About \(appName)",
                action: #selector(delegate!.openAboutWindow(sender:)),
                keyEquivalent: ""
            )
        )
        menu.addItem(
            NSMenuItem(
                title: "Preferences…",
                action: #selector(delegate!.openPreferencesWindow(sender:)),
                keyEquivalent: ""
            )
        )
        menu.addItem(NSMenuItem.separator())
        menu.addItem(
            NSMenuItem(
                title: "Quit",
                action: #selector(delegate!.quit(sender:)),
                keyEquivalent: ""
            )
        )
    }

}
