//
//  GeneralTab.swift
//  Easydict
//
//  Created by Kyle on 2023/12/29.
//  Copyright © 2023 izual. All rights reserved.
//

import AppKit
import Defaults
import LaunchAtLogin
import SFSafeSymbols
import SwiftUI
import UniformTypeIdentifiers

// MARK: - GeneralTab

struct GeneralTab: View {
    // MARK: Internal

    var body: some View {
        Form {
            Section {
                Picker("setting.general.language", selection: $languageState.language) {
                    ForEach(LanguageState.LanguageType.allCases, id: \.rawValue) { language in
                        Text(language.name)
                            .tag(language)
                    }
                }

                Picker(
                    "setting.general.appearance.light_dark_appearance",
                    selection: $appearanceType
                ) {
                    ForEach(AppearanceType.allCases, id: \.rawValue) { option in
                        Text(option.title)
                            .tag(option)
                    }
                }

                fontSizeSlider

                LaunchAtLogin.Toggle {
                    Text("launch_at_startup")
                }
                .onChange(of: LaunchAtLogin.isEnabled) { _, newValue in
                    logSettings(["launch_at_startup": newValue])
                }
            } header: {
                Text("setting.general.app_setting.header")
            }

            Section {
                Toggle(isOn: $enableQueryRecords) {
                    SettingRowLabel(
                        titleKey: "setting.general.query_records",
                        subtitleKey: "setting.general.query_records.description"
                    )
                }
                if enableQueryRecords {
                    Picker("settings.capacity", selection: $historyLimit) {
                        ForEach([100, 500, 1000, 5000], id: \.self) { Text($0.formatted()) }
                    }
                    Text("settings.capacity.note").font(.footnote).foregroundStyle(.secondary)
                }
            }

            Section {
                SheetChevronRow("setting.general.menu_bar") {
                    MenuBarSettingsSheet()
                }

                SheetChevronRow("setting.advance.header.vocabulary_notebook", height: 240) {
                    VocabularyNotebookSettingsSheet()
                }
            } header: {
                Text("setting.general.other.header")
            }
        }
        .formStyle(.grouped)
    }

    // MARK: Private

    @EnvironmentObject private var languageState: LanguageState

    @Default(.historyLimit) private var historyLimit
    @Default(.appearanceType) private var appearanceType
    @Default(.fontSizeOptionIndex) private var fontSizeOptionIndex
    @Default(.enableQueryRecords) private var enableQueryRecords

    private var fontSizeSlider: some View {
        let bindingFontSize = Binding<Double>(
            get: { Double(fontSizeOptionIndex) },
            set: { newValue in fontSizeOptionIndex = UInt(newValue) }
        )

        return VStack(alignment: .leading, spacing: 6) {
            Slider(value: bindingFontSize, in: 0.0 ... 4.0, step: 1) {
                Text("setting.general.font.font_size.label")
            } minimumValueLabel: {
                Text("small")
                    .font(.system(size: 10))
            } maximumValueLabel: {
                Text("large")
                    .font(.system(size: 14))
            }

            Text("hints_keyboard_shortcuts_font_size")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    private func logSettings(_ parameters: [String: Any]) {
        AnalyticsService.logEvent(withName: "settings", parameters: parameters)
    }
}

// MARK: - MenuBarSettingsSheet

private struct MenuBarSettingsSheet: View {
    // MARK: Internal

    var body: some View {
        Form {
            Section {
                Toggle(
                    isOn: $hideMenuBarIcon.didSet(execute: { state in
                        if state {
                            if !shortcutsHaveSetuped {
                                Defaults[.hideMenuBarIcon] = false
                                showRefuseAlert = true
                            } else {
                                showHideMenuBarIconAlert = true
                            }
                        }
                    })
                ) {
                    Text("hide_menu_bar_icon")
                }

                Picker("modify_menubar_icon", selection: $selectedMenuBarIcon) {
                    ForEach(MenuBarIconType.allCases) { option in
                        Label {
                            EmptyView()
                        } icon: {
                            Image(option.rawValue)
                                .renderingMode(.template)
                        }
                        .labelStyle(.iconOnly)
                    }
                }
            }
        }
        .formStyle(.grouped)
        .alert("hide_menu_bar_icon", isPresented: $showRefuseAlert) {
            Button("ok") {
                showRefuseAlert = false
            }
        } message: {
            Text("refuse_hide_menu_bar_icon_msg")
        }
        .alert("hide_menu_bar_icon", isPresented: $showHideMenuBarIconAlert) {
            HStack {
                Button("ok") {
                    showHideMenuBarIconAlert = false
                }
                Button("cancel") {
                    Defaults[.hideMenuBarIcon] = false
                }
            }
        } message: {
            Text("hide_menu_bar_icon_msg")
        }
    }

    // MARK: Private

    @State private var showRefuseAlert = false
    @State private var showHideMenuBarIconAlert = false

    @Default(.hideMenuBarIcon) private var hideMenuBarIcon
    @Default(.selectedMenuBarIcon) private var selectedMenuBarIcon

    private var shortcutsHaveSetuped: Bool {
        Defaults[.inputShortcut] != nil || Defaults[.selectionShortcut] != nil
    }
}

// MARK: - VocabularyNotebookSettingsSheet

private struct VocabularyNotebookSettingsSheet: View {
    // MARK: Internal

    var body: some View {
        Form {
            Section {
                Toggle(isOn: $enableVocabularyNotebook) {
                    SettingRowLabel(
                        titleKey: "setting.advance.vocabulary_notebook",
                        subtitleKey: "setting.advance.vocabulary_notebook_desc"
                    )
                }

                LabeledContent {
                    HStack(spacing: 8) {
                        Text(displayedVocabularyNotebookDirectory)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                            .truncationMode(.middle)

                        Button("setting.advance.vocabulary_notebook_choose_directory") {
                            choosingDirectory = true
                        }
                    }
                } label: {
                    SettingRowLabel(titleKey: "setting.advance.vocabulary_notebook_directory")
                }
                .disabled(!enableVocabularyNotebook)
            }
        }
        .formStyle(.grouped)
        .fileImporter(isPresented: $choosingDirectory, allowedContentTypes: [.folder]) { result in
            guard let url = try? result.get(), FileManager.default.isWritableFile(atPath: url.path) else {
                notWritable = true
                return
            }
            vocabularyNotebookDirectory = url.path
        }
        .alert("setting.advance.vocabulary_notebook_directory_not_writable", isPresented: $notWritable) {
            Button("ok", role: .cancel) {}
        }
    }

    // MARK: Private

    @State private var choosingDirectory = false
    @State private var notWritable = false

    @Default(.enableVocabularyNotebook) private var enableVocabularyNotebook
    @Default(.vocabularyNotebookDirectory) private var vocabularyNotebookDirectory

    /// The directory path shown in the picker row, or a placeholder when unset.
    private var displayedVocabularyNotebookDirectory: String {
        vocabularyNotebookDirectory.isEmpty
            ? String(localized: "setting.advance.vocabulary_notebook_directory_placeholder")
            : vocabularyNotebookDirectory
    }
}

#Preview {
    GeneralTab()
}

// MARK: - TransferTab

struct TransferTab: View {
    // MARK: Internal

    var body: some View {
        Form {
            Section {
                Button { status = nil; importing = true } label: {
                    Label("settings.import", systemSymbol: .squareAndArrowDown)
                }
                Button { status = nil; exporting = true } label: {
                    Label("common.export", systemSymbol: .squareAndArrowUp)
                }
            } footer: {
                Text("settings.transfer.note")
            }
            if let status {
                Text(status)
            }
        }
        .formStyle(.grouped)
        .fileExporter(
            isPresented: $exporting, document: SettingsBackup(),
            contentType: .json, defaultFilename: "Pop"
        ) { result in
            if case .failure = result { status = "settings.transfer.error" }
        }
        .fileImporter(isPresented: $importing, allowedContentTypes: [.json]) { result in
            do {
                let url = try result.get()
                let scoped = url.startAccessingSecurityScopedResource()
                defer { if scoped { url.stopAccessingSecurityScopedResource() } }
                let data = try Data(contentsOf: url)
                let backup = try JSONDecoder().decode(SettingsBackup.self, from: data)
                guard backup.version == 1, backup.values.keys.contains(where: SettingsBackup.names.contains)
                else { throw CocoaError(.fileReadCorruptFile) }
                pending = backup
            } catch {
                status = "settings.transfer.error"
            }
        }
        .confirmationDialog("settings.import", isPresented: Binding(
            get: { pending != nil }, set: { if !$0 { pending = nil } }
        ), titleVisibility: .visible) {
            Button("settings.import") {
                guard let pending else { return }
                pending.apply()
                status = "settings.imported"
            }
        } message: {
            Text("settings.transfer.note")
        }
    }

    // MARK: Private

    @State private var exporting = false
    @State private var importing = false
    @State private var pending: SettingsBackup?
    @State private var status: LocalizedStringKey?
}

// MARK: - SettingsBackup

/// Only portable, non-sensitive switches may cross devices.
private struct SettingsBackup: Codable, FileDocument {
    // MARK: Lifecycle

    init() {
        self.version = 1
        self.values = Dictionary(uniqueKeysWithValues: Self.keys.map { ($0.name, Defaults[$0]) })
    }

    init(configuration: ReadConfiguration) throws {
        guard let data = configuration.file.regularFileContents else { throw CocoaError(.fileReadCorruptFile) }
        self = try JSONDecoder().decode(Self.self, from: data)
    }

    // MARK: Internal

    static let readableContentTypes: [UTType] = [.json]

    static var names: Set<String> { Set(keys.map(\.name)) }

    let version: Int
    let values: [String: Bool]

    func fileWrapper(configuration _: WriteConfiguration) throws -> FileWrapper {
        try FileWrapper(regularFileWithContents: JSONEncoder().encode(self))
    }

    func apply() {
        for key in Self.keys {
            if let value = values[key.name] { Defaults[key] = value }
        }
    }

    // MARK: Private

    private static let keys: [Defaults.Key<Bool>] = [
        .showInputAction, .showHistoryAction, .showFavoriteAction,
        .detectQR, .joinHyphenatedWords, .readSourceAloud, .showSnipAction, .showPasteAction,
        .showCaptureOCRAction, .showPasteOCRAction, .showGoogleQuickLink, .showEudicQuickLink,
        .showQuickActionButton, .pinWindowWhenDisplayed, .enableMarkdownRendering,
        .autoPlayAudio, .autoQueryOCRText, .autoQueryPastedText, .autoQueryWhenTextChanged,
        .replaceNewlineWithSpace, .automaticallyRemoveCodeCommentSymbols, .automaticWordSegmentation,
        .selectQueryTextWhenWindowActivate, .clearQueryWhenInputTranslate,
        .keepPrevResultWhenSelectTranslateTextIsEmpty,
    ]
}
