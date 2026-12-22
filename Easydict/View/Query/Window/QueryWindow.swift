//
//  QueryWindow.swift
//  Easydict
//
//  Copyright © 2026 izual. All rights reserved.
//

import AppKit

/// The panel receives keyboard input without
/// taking the source application's place in the macOS window cycle.
final class QueryWindow: NSPanel, NSWindowDelegate {
    // MARK: Lifecycle

    init() {
        let type = QueryWindowType.fixed
        self.windowType = type
        let frame = QueryWindowMetrics.shared.frame(for: type)
        self.controller = QueryViewController(windowType: type)
        let style: NSWindow.StyleMask = [.borderless, .resizable, .nonactivatingPanel]
        super.init(contentRect: frame, styleMask: style, backing: .buffered, defer: true)
        controller.baseQueryWindow = self
        contentViewController = controller
        isReleasedWhenClosed = false
        isFloatingPanel = true
        hidesOnDeactivate = false
        collectionBehavior.formUnion([.transient, .ignoresCycle])
        isOpaque = false
        backgroundColor = .clear
        hasShadow = true
        isMovableByWindowBackground = true
        delegate = self
    }

    // MARK: Internal

    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }

    let windowType: QueryWindowType
    let controller: QueryViewController
    var resultGrowthAnchor: CGPoint?

    var isPinned = false {
        didSet {
            if isPinned { resultGrowthAnchor = nil }
            level = isPinned ? NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.utilityWindow))) : .normal
            controller.panel.isPinned = isPinned
        }
    }

    override func animationResizeTime(_ newFrame: NSRect) -> TimeInterval { 0.2 }

    override func performKeyEquivalent(with event: NSEvent) -> Bool {
        guard isKeyWindow,
              event.modifierFlags.intersection([.command, .shift, .option, .control, .function]) == .command,
              event.charactersIgnoringModifiers?.lowercased() == "w"
        else {
            return super.performKeyEquivalent(with: event)
        }
        QueryWindowManager.shared.close(self)
        return true
    }

    func windowDidResignKey(_ notification: Notification) {
        QueryWindowManager.shared.dismissIfUnpinned(self)
    }

    func windowWillClose(_ notification: Notification) {
        resultGrowthAnchor = nil
        controller.cancelAutoQuery()
    }

    func windowDidResize(_ notification: Notification) {
        QueryWindowMetrics.shared.save(self)
        controller.windowDidResize()
    }

    func windowDidMove(_ notification: Notification) {
        QueryWindowMetrics.shared.save(self)
    }
}
