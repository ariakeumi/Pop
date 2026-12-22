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
        case .about:
            "setting.about"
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
            if #available(macOS 14.4, *) {
                .translate
            } else {
                .characterBubble
            }
        case .selection:
            .highlighter
        case .screenshot:
            .cameraViewfinder
        case .about:
            .infoBubble
        }
    }
}

// MARK: - SettingView

struct SettingView: View {
    // MARK: Internal

    var body: some View {
        HStack(spacing: 0) {
            List(SettingTab.allCases, selection: sidebarSelection) { tab in
                Label(tab.titleKey, systemSymbol: tab.icon)
                    .labelStyle(.titleAndIcon)
                    .padding(.vertical, 4)
                    .tag(tab)
            }
            .listStyle(.sidebar)
            .frame(width: 200)

            Divider()

            VStack(alignment: .leading, spacing: 0) {
                Text(selection.titleKey)
                    .font(.title2.bold())
                    .padding(.horizontal, 20)
                    .padding(.top, 16)

                detail
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .frame(minWidth: 800, idealWidth: 960, minHeight: 540, idealHeight: 720)
        .onAppear {
            let savedTab = SettingTab(rawValue: settingsSelectedTab) ?? .general
            if selection != savedTab {
                selection = savedTab
            }
        }
        .onChange(of: selection) { _, newValue in
            if settingsSelectedTab != newValue.rawValue {
                settingsSelectedTab = newValue.rawValue
            }
        }
    }

    // MARK: Private

    @State private var selection = SettingTab(rawValue: Defaults[.settingsSelectedTab]) ?? .general

    @Default(.settingsSelectedTab) private var settingsSelectedTab

    private var sidebarSelection: Binding<SettingTab?> {
        Binding(
            get: { selection },
            set: { if let tab = $0 { selection = tab } }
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
        case .about:
            AboutTab()
        }
    }
}

#Preview {
    SettingView()
}
