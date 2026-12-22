//
//  KeyHolderWrapper.swift
//  Easydict
//
//  Created by Sharker on 2024/1/2.
//  Copyright © 2024 izual. All rights reserved.
//

import AppKit
import Defaults
import Magnet
import Sauce
import SFSafeSymbols
import SwiftUI

// MARK: - KeyHolderWrapper

struct KeyHolderWrapper: View {
    let shortcutType: ShortcutAction

    @Binding var confictAlterMessage: ShortcutConfictAlertMessage

    var body: some View {
        if let key = shortcutType.defaultsKey {
            ShortcutRecorder(action: shortcutType, key: key, conflict: $confictAlterMessage)
        }
    }
}

// MARK: - ShortcutRecorder

private struct ShortcutRecorder: View {
    // MARK: Lifecycle

    init(action: ShortcutAction, key: Defaults.Key<KeyCombo?>, conflict: Binding<ShortcutConfictAlertMessage>) {
        self.action = action
        _combo = .init(key)
        _conflict = conflict
    }

    // MARK: Internal

    var body: some View {
        HStack {
            Button {
                if monitor == nil { begin() } else { stop() }
            } label: {
                Group {
                    if monitor != nil {
                        Text("settings.record")
                    } else if let combo {
                        Text(verbatim: combo.keyEquivalentModifierMaskString +
                            (combo.doubledModifiers ? " × 2" : combo.keyEquivalent.uppercased()))
                    } else {
                        Text("shortcut")
                    }
                }
                .frame(maxWidth: .infinity)
            }
            if combo != nil {
                Button {
                    save(nil)
                } label: {
                    Label("common.delete", systemSymbol: .xmarkCircle).labelStyle(.iconOnly)
                }
                .buttonStyle(.borderless)
            }
        }
        .onDisappear { stop() }
        .onReceive(NotificationCenter.default.publisher(for: NSWindow.didResignKeyNotification)) { _ in
            stop()
        }
    }

    // MARK: Private

    @Binding private var conflict: ShortcutConfictAlertMessage
    @State private var monitor: Any?

    private let action: ShortcutAction
    @Default private var combo: KeyCombo?

    /// Match physical keys and double taps while the recording button is active.
    private func begin() {
        let taps = ModifierEventHandler()
        taps.doubleTapped = { flags in
            if let value = KeyCombo(doubledCocoaModifiers: flags) { save(value) }
        }
        monitor = NSEvent.addLocalMonitorForEvents(
            matching: [.keyDown, .flagsChanged, .leftMouseDown, .rightMouseDown]
        ) { event in
            switch event.type {
            case .flagsChanged:
                taps.handleModifiersEvent(with: event.modifierFlags, timestamp: event.timestamp)
                return event
            case .keyDown:
                if event.keyCode == 53 { stop(); return nil }
                if let key = Sauce.shared.key(for: Int(event.keyCode)),
                   let value = KeyCombo(key: key, cocoaModifiers: event.modifierFlags) {
                    save(value)
                }
                return nil
            default:
                DispatchQueue.main.async { stop() }
                return event
            }
        }
    }

    private func stop() {
        if let monitor { NSEvent.removeMonitor(monitor) }
        monitor = nil
    }

    private func save(_ value: KeyCombo?) {
        stop()
        if let value, ShortcutManager.validateShortcut(value, excluding: action) {
            conflict = .init(
                title: String(
                    localized: "shortcut_confict_title \(value.keyEquivalentModifierMaskString + value.characters)"
                ),
                message: String(localized: "shortcut_confict_message \(ShortcutManager.shared.confictShortcutTitle)")
            )
            return
        }
        combo = value
        if value == nil { ShortcutManager.shared.updateMenu(action) }
        ShortcutManager.shared.bindingGlobalShortcutAction(keyCombo: value, action: action)
    }
}
