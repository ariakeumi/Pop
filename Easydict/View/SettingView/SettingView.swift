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
            .translate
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
                    .frame(minHeight: Self.rowHeight)
                    .listRowInsets(EdgeInsets(top: 0, leading: 8, bottom: 0, trailing: 8))
                    .tag(tab)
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

    private static let topInset: CGFloat = 10
    private static let rowHeight: CGFloat = 32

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
