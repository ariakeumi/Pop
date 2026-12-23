//
//  QueryWindowManager.swift
//  Easydict
//
//  Copyright © 2026 izual. All rights reserved.
//

import AppKit

/// Owns the single, lazily created translation panel and its query session.
@MainActor
final class QueryWindowManager {
    // MARK: Lifecycle

    private init() {
        let monitor = EventMonitor.shared
        monitor.currentQueryWindow = { [weak self] in self?.floatingWindow }
        monitor.dismissFloatingWindows = { [weak self] in
            guard let self else { return }
            if let window = floatingWindow { dismissIfUnpinned(window) }
        }
        selection.onQuery = { [weak self] text, action in
            self?.showFloating(queryText: text, actionType: action)
        }
        selection.start()
        // A Space switch can activate another app without passing through the mouse monitor.
        self.activationObserver = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didActivateApplicationNotification, object: nil, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.rememberApplication() }
        }
    }

    // MARK: Internal

    enum CaptureAction {
        case translate
        case copy
        case preview
    }

    static let shared = QueryWindowManager()

    let placement = QueryWindowPlacement()
    let background = BackgroundQuery()

    var floatingWindow: QueryWindow? {
        guard let window = cachedWindow, window.isVisible else { return nil }
        return window
    }

    func focus(_ window: QueryWindow) {
        rememberApplication()
        window.makeKeyAndOrderFront(nil)
        window.controller.focusInputTextView()
    }

    func updateWindowsTitlebarButtonsToolTip() {
        cachedWindow?.controller.panel.updateShortcuts()
    }

    func showFloating(
        queryText text: String?, autoQuery: Bool? = nil, actionType action: ActionType
    ) {
        let window = translationWindow()
        let location = placement.topLeft(for: window, avoidingSelectionIcon: selection.iconVisible)
        let isSelection = action == .autoSelectQuery || action == .shortcutQuery
        var query = text?.removeInvisibleChar().trim()
        if let value = query, !value.isEmpty {
            query = value.removeBooksExcerptInfo()
        } else if isSelection {
            query = config.keepPrevResultWhenEmpty ? nil : ""
        }
        if action == .invokeQuery { EventMonitor.shared.updateSelectedTextEditableState() }
        if !window.isPinned { window.isPinned = config.pinWindowWhenDisplayed }
        window.resultGrowthAnchor = nil
        guard let query else {
            present(window, at: location, allowingGrowth: false)
            return
        }

        selection.record(query, action: action)
        let controller = window.controller
        if window.isPinned {
            controller.updateQueryTextAndParagraphStyle(query, actionType: action)
            focus(window)
        } else {
            controller.reset()
            let followsMouse = isSelection && !query.isEmpty && placement.followsMouse
            if followsMouse, let screen = QueryWindowGeometry.mouseScreen {
                placement.use(screen)
                controller.updateQueryTextAndParagraphStyle(query, actionType: action)
            } else {
                controller.session.model.actionType = action
            }
            present(window, at: location, allowingGrowth: followsMouse)
            if !followsMouse { controller.updateQueryTextAndParagraphStyle(query, actionType: action) }
        }
        if autoQuery ?? config.autoQuerySelectedText {
            controller.startQueryText(query, actionType: action)
        } else if !query.isEmpty {
            controller.session.detect()
        }
        if config.autoCopySelectedText { query.copyToPasteboard() }
    }

    func inputTranslate() {
        rememberApplication()
        guard !Screenshot.shared.isTakingScreenshot else { return }
        toggle(clear: config.clearInput)
    }

    func selectTextTranslate() {
        rememberApplication()
        selection.queryShortcut()
    }

    func capture(_ action: CaptureAction) {
        if action == .translate, let window = floatingWindow { dismissIfUnpinned(window) }
        rememberApplication()
        guard !Screenshot.shared.isTakingScreenshot else { return }
        Screenshot.shared.startCapture { [weak self] image, screen, point in
            guard let self, let image else { return }
            switch action {
            case .translate:
                showImage(image, action: .ocrQuery, screen: screen, point: point)
            case .copy:
                background.recognize(image, screen: screen, point: point)
            case .preview:
                Task {
                    do {
                        try await AppleOCREngine().showOCRWindow(image: image)
                    } catch {
                        logError("Failed to preview OCR: \(error)")
                    }
                }
            }
        }
    }

    func pasteboardTranslate() {
        let pasteboard = NSPasteboard.general
        if let image = pasteboard.image {
            showImage(image, action: .pasteboardOCR, screen: nil, point: .zero)
        } else if !pasteboard.string.isEmpty {
            showFloating(queryText: pasteboard.string, autoQuery: true, actionType: .pasteboardTranslate)
        }
    }

    func retry() {
        guard !Screenshot.shared.isTakingScreenshot, let window = floatingWindow,
              NSApp.keyWindow === window else { return }
        window.controller.session.retry(language: .auto)
    }

    func closeWindowOrExitScreenshot() {
        if Screenshot.shared.isTakingScreenshot {
            Screenshot.shared.finishCapture(nil)
        } else {
            closeFloatingWindow()
        }
    }

    func dismissIfUnpinned(_ window: QueryWindow) {
        if !window.isPinned { close(window) }
    }

    func closeFloatingWindow() {
        if let window = floatingWindow { close(window) }
    }

    func close(_ window: QueryWindow) {
        guard window.isVisible, !closing else { return }
        closing = true
        defer { closing = false }
        // A resign-key dismissal must not take focus back from the incoming panel.
        let restoreFocus = window.isKeyWindow && settingsWindow == nil
        window.isPinned = false
        window.close()
        scheduleRelease(of: window)
        if restoreFocus { activeLastFrontmostApplication() }
    }

    func activeLastFrontmostApplication() {
        if let previous = lastApplication, !previous.isTerminated {
            previous.activate(options: [.activateAllWindows])
        }
        lastApplication = nil
    }

    // MARK: Private

    private var releaseTask: Task<(), Never>?
    private let config = MyConfiguration.shared
    private lazy var selection = QuerySelection(placement: placement)
    private var cachedWindow: QueryWindow?
    private var closing = false
    private var lastApplication: NSRunningApplication?
    private var activationObserver: NSObjectProtocol?

    private var settingsWindow: NSWindow? {
        NSApp.windows.first { $0.identifier?.rawValue == AppConstants.settingsWindowID && $0.isVisible }
    }

    private func translationWindow() -> QueryWindow {
        releaseTask?.cancel()
        if let cachedWindow { return cachedWindow }
        let window = QueryWindow()
        cachedWindow = window
        return window
    }

    /// Keep quick reopen fast without retaining the entire result hierarchy indefinitely.
    private func scheduleRelease(of window: QueryWindow) {
        releaseTask?.cancel()
        releaseTask = Task { [weak self, weak window] in
            do { try await Task.sleep(for: .seconds(2)) } catch { return }
            guard let self, let window, cachedWindow === window, !window.isVisible else { return }
            window.controller.discardResultViews()

            // Clearing the session also stops requests, OCR and audio. Keep the original one-minute grace period.
            do { try await Task.sleep(for: .seconds(58)) } catch { return }
            guard cachedWindow === window, !window.isVisible,
                  !config.keepPrevResultWhenEmpty, config.clearInput else { return }
            window.controller.clearAll()
            cachedWindow = nil
        }
    }

    private func rememberApplication() {
        let app = NSWorkspace.shared.frontmostApplication
        if app?.bundleIdentifier != Bundle.main.bundleIdentifier { lastApplication = app }
    }

    private func toggle(clear: Bool) {
        if let window = floatingWindow {
            close(window)
        } else {
            showFloating(queryText: clear ? "" : nil, actionType: .none)
        }
    }

    private func showImage(_ image: NSImage, action: ActionType, screen: NSScreen?, point: CGPoint) {
        let window = translationWindow()
        let target = placement.followsMouse && !window.isPinned ? screen : nil
        if let target {
            window.resultGrowthAnchor = nil
            placement.use(target)
        }
        window.controller.reset()
        if screen != nil, window.isPinned, window.isVisible {
            focus(window)
        } else if let target {
            if config.pinWindowWhenDisplayed { window.isPinned = true }
            let top = CGPoint(x: point.x, y: min(point.y, target.visibleFrame.maxY))
            present(window, at: top, allowingGrowth: true)
        } else {
            showFloating(queryText: nil, actionType: action)
        }
        window.controller.startOCRImage(
            image, actionType: action, autoQuery: config.autoQueryOCRText, captureScreen: screen
        )
    }

    private func present(_ window: QueryWindow, at top: CGPoint, allowingGrowth: Bool) {
        selection.dismissIcon()
        rememberApplication()
        guard !Screenshot.shared.isTakingScreenshot else { return }
        settingsWindow?.close()
        placement.place(window, at: top, allowingGrowth: allowingGrowth)
        window.level = .modalPanel
        window.makeKeyAndOrderFront(nil)
        window.controller.focusInputTextView()
    }
}
