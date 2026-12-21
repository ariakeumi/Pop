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
            if google { link("google_icon", OpenLinkButton.google, tooltip("open_in_google", panel.shortcuts.google)) }
            if eudic { link("Eudic", OpenLinkButton.eudic, tooltip("open_in_eudic", panel.shortcuts.eudic)) }
            if quickActions { menu }
        }
        .buttonStyle(.plain)
        .font(.system(size: 13, weight: .medium))
        .padding(.horizontal, 12)
    }

    // MARK: Private

    @Default(.showGoogleQuickLink) private var google
    @Default(.showEudicQuickLink) private var eudic
    @Default(.showQuickActionButton) private var quickActions
    @Default(.enableQueryRecords) private var records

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
