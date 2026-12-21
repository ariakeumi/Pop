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
        self.titleBar = QueryTitleBar(frame: NSRect(x: 0, y: 0, width: frame.width, height: 30))
        let style: NSWindow.StyleMask = [.titled, .resizable, .nonactivatingPanel]
        super.init(contentRect: frame, styleMask: style, backing: .buffered, defer: true)
        controller.baseQueryWindow = self
        contentViewController = controller
        isReleasedWhenClosed = false
        isFloatingPanel = true
        hidesOnDeactivate = false
        collectionBehavior.formUnion([.transient, .ignoresCycle])
        for button in [NSWindow.ButtonType.closeButton, .miniaturizeButton, .zoomButton] {
            standardWindowButton(button)?.isHidden = true
        }
        isMovableByWindowBackground = true
        level = .normal
        titlebarAppearsTransparent = true
        titleVisibility = .hidden
        delegate = self
        backgroundColor = NSColor(name: nil) { appearance in
            QueryColors.palette(for: appearance).window
        }
        titleBar.menuActionBlock = { [weak controller] action in controller?.receiveTitlebarAction(action) }
        installTitleBar()
    }

    // MARK: Internal

    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }

    let windowType: QueryWindowType
    let controller: QueryViewController
    let titleBar: QueryTitleBar
    var resultGrowthAnchor: CGPoint?

    var isPinned = false {
        didSet {
            if isPinned { resultGrowthAnchor = nil }
            level = isPinned ? NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.utilityWindow))) : .normal
            titleBar.pin = isPinned
        }
    }

    override func animationResizeTime(_ newFrame: NSRect) -> TimeInterval { 0.2 }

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

    // MARK: Private

    private func installTitleBar() {
        // AppKit has changed the title container's index. It is the last sibling of the content view.
        guard let host = contentView?.superview?.subviews.last, host !== contentView else { return }
        titleBar.translatesAutoresizingMaskIntoConstraints = false
        host.addSubview(titleBar)
        NSLayoutConstraint.activate([
            titleBar.leadingAnchor.constraint(equalTo: host.leadingAnchor),
            titleBar.trailingAnchor.constraint(equalTo: host.trailingAnchor),
            titleBar.topAnchor.constraint(equalTo: host.topAnchor),
            titleBar.bottomAnchor.constraint(equalTo: host.bottomAnchor),
        ])
    }
}
