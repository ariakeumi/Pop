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
        HStack(spacing: 0) {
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
            .listStyle(.sidebar)
            .contentMargins(.top, Self.topInset, for: .scrollContent)
            .scrollContentBackground(.hidden)
            .frame(width: 200)
            .background(.regularMaterial, ignoresSafeAreaEdges: .top)

            Divider()
                .ignoresSafeArea(edges: .top)

            VStack(alignment: .leading, spacing: 0) {
                Text(selection.titleKey)
                    .font(.title2.bold())
                    .frame(minHeight: Self.rowHeight)
                    .padding(.horizontal, 20)
                    .padding(.top, Self.topInset)

                detail
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .frame(minWidth: 800, idealWidth: 960, minHeight: 540, idealHeight: 720)
        .background(SettingsTitleBar())
    }

    // MARK: Private

    private static let topInset: CGFloat = 10
    private static let rowHeight: CGFloat = 32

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
            Label(tab.titleKey, systemSymbol: tab.icon)
                .frame(minHeight: 26)
                .tag(tab)
        }
    }
}

// MARK: - SettingsTitleBar

// Settings can retain its standard title bar despite the scene's hiddenTitleBar style.
private struct SettingsTitleBar: NSViewRepresentable {
    // MARK: Internal

    func makeNSView(context _: Context) -> NSView {
        TitleBarView()
    }

    func updateNSView(_: NSView, context _: Context) {}

    // MARK: Private

    private final class TitleBarView: NSView {
        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            guard let window else { return }
            DispatchQueue.main.async { [weak self, weak window] in
                guard let window, self?.window === window else { return }
                window.titleVisibility = .hidden
                window.titlebarAppearsTransparent = true
                window.titlebarSeparatorStyle = .none
            }
        }
    }
}

#Preview {
    SettingView()
}
