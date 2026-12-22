//
//  SettingView.swift
//  Easydict
//
//  Created by Kyle on 2023/12/29.
//  Copyright © 2023 izual. All rights reserved.
//

import Defaults
import SFSafeSymbols
import SwiftUI

// MARK: - SettingTab

enum SettingTab: String, CaseIterable, Identifiable {
    case general
    case shortcuts
    case ocr
    case service
    case translation
    case selection
    case screenshot
    case window
    case speech
    case favorites
    case history
    case privacy
    case transfer
    case about

    // MARK: Internal

    var id: String { rawValue }

    var titleKey: LocalizedStringKey {
        switch self {
        case .general:
            "setting_general"
        case .shortcuts:
            "shortcut"
        case .ocr:
            "setting.advance.ocr_service"
        case .service:
            "setting.tab.translation_services"
        case .translation:
            "setting.tab.translation"
        case .selection:
            "setting.tab.selection"
        case .screenshot:
            "setting.tab.screenshot"
        case .window:
            "setting.translation.sheet.window_and_display"
        case .speech:
            "setting.translation.sheet.language_and_speech"
        case .favorites:
            "favorites.tab"
        case .history:
            "history.tab"
        case .privacy:
            "privacy"
        case .transfer:
            "settings.transfer"
        case .about:
            "setting.about"
        }
    }

    var sidebarTitleKey: LocalizedStringKey {
        switch self {
        case .window: "setting.advance.window_management.header"
        case .speech: "setting.translation.speech.header"
        default: titleKey
        }
    }

    var icon: SFSymbol {
        switch self {
        case .general:
            .gear
        case .shortcuts:
            .keyboard
        case .ocr:
            .textViewfinder
        case .service:
            .briefcase
        case .translation:
            .translate
        case .selection:
            .highlighter
        case .screenshot:
            .cameraViewfinder
        case .window:
            .macwindow
        case .speech:
            .speakerWave2
        case .favorites:
            .star
        case .history:
            .clock
        case .privacy:
            .handRaised
        case .transfer:
            .arrowUpArrowDown
        case .about:
            .infoBubble
        }
    }
}

// MARK: - SettingView

struct SettingView: View {
    // MARK: Internal

    var body: some View {
        NavigationSplitView {
            List(selection: sidebarSelection) {
                Section("setting.tab.translation") {
                    rows([.translation, .service, .window, .speech, .selection])
                    if records {
                        rows([.favorites, .history])
                    }
                }
                Section("OCR") {
                    rows([.screenshot, .ocr])
                }
                Section("setting_general") {
                    rows([.general, .shortcuts, .transfer, .privacy, .about])
                }
            }
        } detail: {
            detail
                .navigationTitle(selection.titleKey)
        }
        .frame(minWidth: 800, idealWidth: 960, minHeight: 540, idealHeight: 720)
    }

    // MARK: Private

    @Default(.enableQueryRecords) private var records
    @Default(.settingsSelectedTab) private var settingsSelectedTab

    private var selection: SettingTab {
        let tab = SettingTab(rawValue: settingsSelectedTab) ?? .general
        if !records, tab == .favorites || tab == .history { return .general }
        return tab
    }

    private var sidebarSelection: Binding<SettingTab?> {
        Binding(
            get: { selection },
            set: { if let tab = $0 { settingsSelectedTab = tab.rawValue } }
        )
    }

    @ViewBuilder
    private var detail: some View {
        switch selection {
        case .general:
            GeneralTab()
        case .shortcuts:
            Form {
                ShortcutListSection("global_shortcut_setting", actions: ShortcutAction.globalActions)
                ShortcutListSection("app_shortcut_setting", actions: ShortcutAction.appActions)
            }
            .formStyle(.grouped)
        case .ocr:
            OCRServiceTab()
        case .service:
            ServiceTab()
        case .translation:
            TranslationTab()
        case .selection:
            SelectionTab()
        case .screenshot:
            ScreenshotTab()
        case .window:
            WindowDisplaySheet()
        case .speech:
            LanguageAndSpeechSheet()
        case .favorites:
            FavoritesTab(selectedSection: .favorites)
        case .history:
            FavoritesTab(selectedSection: .history)
        case .privacy:
            PrivacyTab()
        case .transfer:
            TransferTab()
        case .about:
            AboutTab()
        }
    }

    private func rows(_ tabs: [SettingTab]) -> some View {
        ForEach(tabs) { tab in
            Label(tab.sidebarTitleKey, systemSymbol: tab.icon)
                .tag(tab)
        }
    }
}

#Preview {
    SettingView()
}
