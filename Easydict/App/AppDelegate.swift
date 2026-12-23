//
//  AppDelegate.swift
//  Easydict
//
//  Created by tisfeng on 2022/10/30.
//  Copyright © 2023 izual. All rights reserved.
//

import AppKit
import Combine
import Darwin

// MARK: - AppDelegate

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    // MARK: Internal

    func applicationDidFinishLaunching(_ notification: Notification) {
        logInfo("程序启动")
        ShortcutManager.shared.setupShortcut()
        NSApp.setActivationPolicy(.accessory)
        _ = QueryWindowManager.shared
        NSAppleEventManager.shared().setEventHandler(
            self,
            andSelector: #selector(handleURL(_:withReplyEvent:)),
            forEventClass: AEEventClass(kInternetEventClass),
            andEventID: AEEventID(kAEGetURL)
        )
        NSApp.appearance = MyConfiguration.shared.appearance.appKitAppearance
        NotificationCenter.default.publisher(for: NSWindow.willCloseNotification)
            .filter { note in
                guard let window = note.object as? NSWindow else { return false }
                return window is QueryWindow || window.identifier?.rawValue == AppConstants.settingsWindowID
            }
            // Don't retain the closed window while waiting for result views to be released.
            .map { _ in () }
            .debounce(for: .seconds(3), scheduler: DispatchQueue.main)
            .sink { _ in
                guard !NSApp.windows.contains(where: { $0.isVisible && $0.canBecomeKey }) else { return }
                DispatchQueue.global(qos: .utility).async {
                    malloc_zone_pressure_relief(nil, 0)
                }
            }
            .store(in: &subscriptions)
        NotificationCenter.default.publisher(for: .vocabularyNotebookWriteFailed)
            .receive(on: DispatchQueue.main)
            .sink { notification in
                let directory = notification.userInfo?[UserInfoKey.vocabularyNotebookDirectory] as? String
                let alert = NSAlert()
                alert.alertStyle = .warning
                alert.messageText = String(localized: "vocabulary_notebook.write_failed_message")
                alert.informativeText = directory ?? ""
                alert.addButton(withTitle: String(localized: "ok"))
                alert.runModal()
            }
            .store(in: &subscriptions)
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        false
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        if !flag { QueryWindowManager.shared.inputTranslate() }
        return true
    }

    // MARK: Private

    private var subscriptions = Set<AnyCancellable>()

    @objc
    private func handleURL(_ event: NSAppleEventDescriptor, withReplyEvent reply: NSAppleEventDescriptor) {
        guard let rawURL = event.paramDescriptor(forKeyword: AEKeyword(keyDirectObject))?.stringValue,
              let query = QueryURL.text(from: rawURL) else { return }
        QueryWindowManager.shared.showFloating(
            queryText: query, autoQuery: true,
            actionType: .invokeQuery
        )
    }
}

// MARK: - QueryURL

/// Only explicit text queries may enter through Apple events.
enum QueryURL {
    // MARK: Internal

    static func isAppURL(_ text: String) -> Bool {
        guard let separator = text.range(of: "://") else { return false }
        return isAppScheme(String(text[..<separator.lowerBound]).removeInvisibleChar().trim())
    }

    static func text(from rawURL: String) -> String? {
        guard let separator = rawURL.range(of: "://query?text="),
              isAppScheme(String(rawURL[..<separator.lowerBound])) else { return nil }

        // PopClip can supply unescaped ampersands, hashes, slashes and literal percent signs.
        // Decode once, keeping encoded plus signs distinct from spaces.
        let encoded = rawURL[separator.upperBound...].replacingOccurrences(of: "+", with: " ")
        let query = (encoded.removingPercentEncoding ?? encoded).removeInvisibleChar().trim()
        guard !query.isEmpty, !isAppURL(query) else { return nil }
        return query
    }

    // MARK: Private

    private static func isAppScheme(_ scheme: String) -> Bool {
        ["easydict", "easydictd"].contains(scheme.lowercased())
    }
}
