//
//  FocusedWindow.swift
//  Jumpcut
//
//  Created by Steve Cook on 12/29/26.
//
//  Utility library to figure out what window has focus, so we can
//  put the bezel in the right place. Largely based on examination of
//  Rectangle <https://github.com/rxhanson/Rectangle>. Every lookup
//  will silently fail without Accessibility access or if we don't receive
//  a timely response.

import Cocoa

public enum FocusedWindow {

    // Our Accessibility calls are running on the main thread; we want
    // to terminate quickly and use a fallback mechanism rather than
    // have a visible delay.
    private static let messagingTimeout: Float = 0.1

    public static func frame() -> CGRect? {
        let systemWide = AXUIElementCreateSystemWide()
        AXUIElementSetMessagingTimeout(systemWide, messagingTimeout)
        guard let window = frontmostAppWindow() ?? systemWideFocusedWindow(systemWide),
              let primary = NSScreen.screens.first else {
            return nil
        }
        var origin = CGPoint.zero
        var size = CGSize.zero
        guard let originValue = axValue(window, kAXPositionAttribute),
              let sizeValue = axValue(window, kAXSizeAttribute),
              AXValueGetValue(originValue, .cgPoint, &origin),
              AXValueGetValue(sizeValue, .cgSize, &size) else {
            return nil
        }
        // Accessibility measures from the primary screen's top left, y down; AppKit from its
        // bottom left, y up.
        return CGRect(
            origin: CGPoint(x: origin.x, y: primary.frame.maxY - origin.y - size.height),
            size: size
        )
    }

    private static func frontmostAppWindow() -> AXUIElement? {
        // Pre-0.85, Jumpcut came to the front when the bezel activated;
        // this approach wouldn't have worked.
        guard let app = NSWorkspace.shared.frontmostApplication,
              app != NSRunningApplication.current else {
            return nil
        }
        return element(AXUIElementCreateApplication(app.processIdentifier), kAXFocusedWindowAttribute)
    }

    private static func systemWideFocusedWindow(_ systemWide: AXUIElement) -> AXUIElement? {
        // The window holding the system-wide focused element: for apps that don't report
        // a focused window of their own (reportedly some Electron and Java apps). After
        // Rectangle's getSystemWideFocusedWindowElement.
        guard let focused = element(systemWide, kAXFocusedUIElementAttribute) else {
            return nil
        }
        var pid: pid_t = 0
        guard AXUIElementGetPid(focused, &pid) == .success,
              pid != NSRunningApplication.current.processIdentifier else {
            return nil
        }
        if (attribute(focused, kAXRoleAttribute) as? String) == kAXWindowRole {
            return focused
        }
        // A control, such as a text field: use the window it's in.
        return element(focused, kAXWindowAttribute)
    }

    private static func attribute(_ element: AXUIElement, _ attribute: String) -> CFTypeRef? {
        var value: CFTypeRef?
        guard AXUIElementCopyAttributeValue(element, attribute as CFString, &value) == .success else {
            return nil
        }
        return value
    }

    // An attribute whose value is another Accessibility element, such as a window, or nil.
    private static func element(_ element: AXUIElement, _ attribute: String) -> AXUIElement? {
        guard let value = self.attribute(element, attribute), CFGetTypeID(value) == AXUIElementGetTypeID() else {
            return nil
        }
        return (value as! AXUIElement) // swiftlint:disable:this force_cast
    }

    // An AXValue attribute, such as a position or size, or nil. The caller unpacks it with
    // AXValueGetValue into a variable of the matching concrete type: a generic one draws a
    // warning, since the raw write could land on an object reference.
    private static func axValue(_ element: AXUIElement, _ attribute: String) -> AXValue? {
        guard let value = self.attribute(element, attribute), CFGetTypeID(value) == AXValueGetTypeID() else {
            return nil
        }
        return (value as! AXValue) // swiftlint:disable:this force_cast
    }
}
