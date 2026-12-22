//
//  QueryTitleBar.swift
//  Easydict
//
//  Copyright © 2026 izual. All rights reserved.
//

import Defaults
import SFSafeSymbols
import SwiftUI

// MARK: - TitlebarQuickAction

/// Keeps the query window's shortcuts and quick actions scoped to the owning panel.
enum TitlebarQuickAction: Int {
    case removeCommentBlockSymbols
    case wordsSegmentation
    case replaceNewlineWithSpace
    case addFavorite
}

// MARK: - QueryTitleBar

struct QueryTitleBar: View {
    // MARK: Internal

    let panel: QueryPanelModel

    var body: some View {
        HStack(spacing: 5) {
            Button { panel.window?.isPinned.toggle() } label: {
                Image(systemSymbol: panel.isPinned ? .pinFill : .pin)
                    .foregroundStyle(panel.isPinned ? Color.accentColor : Color.primary)
                    .frame(width: 28, height: 28)
                    .background(.tint.opacity(panel.isPinned ? 0.14 : 0), in: Circle())
            }
            .help(tooltip(panel.isPinned ? "unpin" : "pin", panel.shortcuts.pin))
            .accessibilityLabel(Text(panel.isPinned ? "unpin" : "pin"))
            Spacer(minLength: 0)
            if panel.showsLanguages {
                LanguageBarView(panel: panel)
                Spacer(minLength: 0)
            }
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 6) { actions }.labelStyle(.iconOnly).fixedSize()
                Menu {
                    actions
                } label: {
                    Image(systemSymbol: .ellipsisCircle)
                }
                .menuIndicator(.hidden)
            }
            if google { link("google_icon", OpenLinkButton.google, tooltip("open_in_google", panel.shortcuts.google)) }
            if eudic { link("Eudic", OpenLinkButton.eudic, tooltip("open_in_eudic", panel.shortcuts.eudic)) }
            if quickActions { menu }
        }
        .buttonStyle(.plain)
        .font(.system(size: 13, weight: .medium))
        .padding(.horizontal, 12)
    }

    // MARK: Private

    @Default(.showPasteOCRAction) private var showPasteOCRAction
    @Default(.showCaptureOCRAction) private var showCaptureOCRAction
    @Default(.showPasteAction) private var showPasteAction
    @Default(.showHistoryAction) private var showHistoryAction
    @Default(.showFavoriteAction) private var showFavoriteAction
    @Default(.showInputAction) private var showInputAction
    @Default(.showSnipAction) private var showSnipAction
    @Default(.showGoogleQuickLink) private var google
    @Default(.showEudicQuickLink) private var eudic
    @Default(.showQuickActionButton) private var quickActions
    @Default(.enableQueryRecords) private var records

    @ViewBuilder private var actions: some View {
        Group {
            if showSnipAction { shortcut(.snipTranslate) }
            if showPasteAction { shortcut(.pasteboardTranslate) }
            if showCaptureOCRAction { shortcut(.screenshotOCR) }
            if showPasteOCRAction { shortcut(.pasteboardOCR) }
            if showInputAction {
                Button {
                    let key = windowConfigurationKey(.inputFieldCellVisible, windowType: .fixed, defaultValue: true)
                    Defaults[key].toggle()
                    NotificationCenter.default.post(name: .didChangeWindowConfiguration, object: nil)
                } label: {
                    Label("settings.toggle_input", systemSymbol: .keyboard)
                }
                .help("settings.toggle_input")
            }
            if records, showHistoryAction {
                Button {
                    Defaults[.settingsSelectedTab] = SettingTab.history.rawValue
                    NotificationCenter.default.post(name: .openSettings, object: nil)
                } label: {
                    Label("history.tab", systemSymbol: .clock)
                }
                .help("history.tab")
            }
            if records, showFavoriteAction {
                Button { panel.performAction?(.addFavorite) } label: {
                    Label("add_to_favorites", systemSymbol: .star)
                }
                .help("add_to_favorites")
            }
        }
    }

    private var menu: some View {
        Menu {
            if records {
                Button("add_to_favorites") { panel.performAction?(.addFavorite) }
            }
            Button("replace_newline_with_space") { panel.performAction?(.replaceNewlineWithSpace) }
            Button("remove_code_comment_symbols") { panel.performAction?(.removeCommentBlockSymbols) }
            Button("split_words") { panel.performAction?(.wordsSegmentation) }
            Divider()
            Button("open_app_settings") {
                NotificationCenter.default.post(name: .openSettings, object: nil)
            }
        } label: {
            Image(systemSymbol: .ellipsisCircle).font(.system(size: 16)).frame(width: 26, height: 28)
        }
        .menuStyle(.borderlessButton)
        .menuIndicator(.hidden)
        .fixedSize()
        .help(Text("quick_action"))
        .accessibilityLabel(Text("quick_action"))
    }

    private func shortcut(_ action: ShortcutAction) -> some View {
        let title = LocalizedStringKey(action.localizedStringKey())
        return Button { action.executeAction() } label: {
            Label(title, systemSymbol: action.icon).labelStyle(.iconOnly)
        }
        .help(title)
    }

    private func link(_ icon: String, _ url: String, _ title: String) -> some View {
        Button { OpenLinkButton.open(url, in: panel.window) } label: {
            Image(icon).resizable().frame(width: 17, height: 17).frame(width: 24, height: 28)
        }
        .help(title)
        .accessibilityLabel(title)
    }

    private func tooltip(_ key: String, _ shortcut: String) -> String {
        let title = NSLocalizedString(key, comment: "")
        return shortcut.isEmpty ? title : "\(title)  \(shortcut)"
    }
}
