//
//  TranslationSheets.swift
//  Easydict
//
//  Created by tisfeng on 2026/12/10.
//  Copyright © 2026 izual. All rights reserved.
//

import Defaults
import SwiftUI

// MARK: - WindowDisplaySheet

/// Settings for window positions, display rendering, and quick links.
struct WindowDisplaySheet: View {
    // MARK: Internal

    var body: some View {
        Form {
            Section {
                Picker(
                    "setting.advance.window.fixed_window_position",
                    selection: $fixedWindowPosition
                ) {
                    ForEach(WindowPosition.allCases, id: \.rawValue) { option in
                        Text(option.localizedStringResource)
                            .tag(option)
                    }
                }

                Picker("settings.input_height", selection: $inputHeightLimit) {
                    Text("settings.auto_height").tag(0)
                    ForEach([100, 150, 200, 250, 300], id: \.self) { Text(verbatim: "\($0) pt") }
                }
                .onChange(of: inputHeightLimit) {
                    NotificationCenter.default.post(name: .didChangeWindowConfiguration, object: nil)
                }

                Toggle("setting.advance.pin_window_when_showing", isOn: $pinWindowWhenDisplayed)

                Picker(
                    "setting.advance.window.max_height_percentage",
                    selection: $maxWindowHeightPercentageValue
                ) {
                    ForEach(MaxWindowHeightPercentageOption.allCases) { option in
                        Text(option.title)
                            .tag(option)
                    }
                }
                .onChange(of: maxWindowHeightPercentageValue) {
                    NotificationCenter.default.post(
                        name: .maxWindowHeightSettingsChanged,
                        object: nil
                    )
                }
            } header: {
                Text("setting.advance.window_management.header")
            }

            Section {
                WindowConfigurationView(windowType: .fixed)
                Toggle(
                    "setting.general.display.enable_markdown_rendering",
                    isOn: $enableMarkdownRendering
                )
            } header: {
                Text("setting.general.display.header")
            } footer: {
                Text("setting.general.display.enable_markdown_rendering.description")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }

            Section {
                Toggle(LocalizedStringKey(ShortcutAction.snipTranslate.localizedStringKey()), isOn: $showSnipAction)
                Toggle(
                    LocalizedStringKey(ShortcutAction.pasteboardTranslate.localizedStringKey()),
                    isOn: $showPasteAction
                )
                Toggle(
                    LocalizedStringKey(ShortcutAction.screenshotOCR.localizedStringKey()),
                    isOn: $showCaptureOCRAction
                )
                Toggle(LocalizedStringKey(ShortcutAction.pasteboardOCR.localizedStringKey()), isOn: $showPasteOCRAction)
                Toggle("settings.toggle_input", isOn: $showInputAction)
                if records {
                    Toggle("history.tab", isOn: $showHistoryAction)
                    Toggle("add_to_favorites", isOn: $showFavoriteAction)
                }
                Toggle("show_google_quick_link", isOn: $showGoogleQuickLink)
                Toggle("show_eudic_quick_link", isOn: $showEudicQuickLink)
                Toggle("show_setting_quick_link", isOn: $showQuickActionButton)
            } header: {
                Text("setting.general.quick_link.header")
            }
        }
        .formStyle(.grouped)
    }

    // MARK: Private

    @Default(.showPasteOCRAction) private var showPasteOCRAction
    @Default(.showCaptureOCRAction) private var showCaptureOCRAction
    @Default(.showPasteAction) private var showPasteAction
    @Default(.enableQueryRecords) private var records
    @Default(.showHistoryAction) private var showHistoryAction
    @Default(.showFavoriteAction) private var showFavoriteAction
    @Default(.showInputAction) private var showInputAction
    @Default(.showSnipAction) private var showSnipAction
    @Default(.inputHeightLimit) private var inputHeightLimit
    @Default(.fixedWindowPosition) private var fixedWindowPosition
    @Default(.pinWindowWhenDisplayed) private var pinWindowWhenDisplayed
    @Default(.maxWindowHeightPercentage) private var maxWindowHeightPercentageValue

    @Default(.enableMarkdownRendering) private var enableMarkdownRendering

    @Default(.showGoogleQuickLink) private var showGoogleQuickLink
    @Default(.showEudicQuickLink) private var showEudicQuickLink
    @Default(.showQuickActionButton) private var showQuickActionButton
}

// MARK: - LanguageAndSpeechSheet

/// Settings for language detection and text-to-speech playback.
struct LanguageAndSpeechSheet: View {
    // MARK: Internal

    var body: some View {
        Form {
            Section {
                Picker(
                    "setting.general.language.language_detect_optimize",
                    selection: $languageDetectOptimize
                ) {
                    ForEach(LanguageDetectOptimize.allCases, id: \.rawValue) { option in
                        Text(option.localizedStringResource)
                            .tag(option)
                    }
                }

                LabeledContent("setting.advance.min_classical_chinese_text_detect_length") {
                    TextField(
                        text: $minClassicalChineseTextDetectLength,
                        prompt: Text(verbatim: "\(AppConstants.minClassicalChineseLength)")
                    ) {
                        EmptyView()
                    }
                    .frame(width: 100)
                    .fixedSize(horizontal: true, vertical: false)
                    .onChange(of: minClassicalChineseTextDetectLength) { _, newValue in
                        minClassicalChineseTextDetectLength = newValue.filter { $0.isNumber }
                        logInfo(
                            "Min classical Chinese text detect length: \(minClassicalChineseTextDetectLength)"
                        )
                    }
                }

                Toggle("setting.advance.enable_beta_feature", isOn: $enableBetaFeature)
            } header: {
                Text("setting.general.query_language.header")
            }

            Section {
                Picker("setting.advance.default_tts_service", selection: $defaultTTSServiceType) {
                    ForEach(TTSServiceType.allCases, id: \.rawValue) { option in
                        Text(option.localizedStringResource)
                            .tag(option)
                    }
                }

                Toggle(isOn: $preferYoudaoTTSForEnglishWord) {
                    SettingRowLabel(
                        titleKey: "setting.advance.prefer_youdao_tts_for_english_word",
                        subtitleKey: "setting.advance.prefer_youdao_tts_for_english_word_desc"
                    )
                }

                Toggle("settings.read", isOn: $readSourceAloud)
                if !readSourceAloud {
                    Toggle("setting.general.voice.auto_play_word_audio", isOn: $autoPlayAudio)
                }

                Picker("setting.general.voice.english_pronunciation", selection: $pronunciation) {
                    ForEach(EnglishPronunciation.allCases, id: \.rawValue) { option in
                        Text(option.localizedStringResource)
                            .tag(option)
                    }
                }
            } header: {
                Text("setting.translation.speech.header")
            }
        }
        .formStyle(.grouped)
    }

    // MARK: Private

    @Default(.languageDetectOptimize) private var languageDetectOptimize
    @Default(.minClassicalChineseTextDetectLength) private var minClassicalChineseTextDetectLength
    @Default(.enableBetaFeature) private var enableBetaFeature

    @Default(.defaultTTSServiceType) private var defaultTTSServiceType
    @Default(.preferYoudaoTTSForEnglishWord) private var preferYoudaoTTSForEnglishWord
    @Default(.readSourceAloud) private var readSourceAloud
    @Default(.autoPlayAudio) private var autoPlayAudio
    @Default(.pronunciation) private var pronunciation
}

// MARK: - TranslationBehaviorSections

/// Settings for input box behavior and query text processing.
struct TranslationBehaviorSections: View {
    // MARK: Internal

    var body: some View {
        Section {
            Toggle("clear_input_when_translating", isOn: $clearInput)
            Toggle(
                "keep_prev_result_when_selected_text_is_empty",
                isOn: $keepPrevResultWhenEmpty
            )
            Toggle(
                "select_query_text_when_window_activate",
                isOn: $selectQueryTextWhenWindowActivate
            )
        } header: {
            Text("setting.general.input.header")
        }

        Section {
            Toggle("auto_query_pasted_text", isOn: $autoQueryPastedText)
            Toggle("auto_query_when_text_changed", isOn: $autoQueryWhenTextChanged)
            Toggle("auto_copy_first_translated_text", isOn: $autoCopyFirstTranslatedText)
        } header: {
            Text("setting.general.auto_query.header")
        }

        Section {
            Toggle("settings.hyphen", isOn: $joinHyphenatedWords)
            Toggle(
                "setting.advance.automatically_replace_newline_with_space",
                isOn: $replaceNewlineWithSpace
            )
            Toggle(
                "setting.advance.automatically_remove_code_comment_symbols",
                isOn: $automaticallyRemoveCodeCommentSymbols
            )
            Toggle(
                "setting.advance.automatically_split_words",
                isOn: $automaticWordSegmentation
            )
        } header: {
            Text("setting.advance.header.query_text_processing")
        } footer: {
            Text("setting.advance.footer.query_text_processing_desc")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    // MARK: Private

    @Default(.autoQueryPastedText) private var autoQueryPastedText
    @Default(.autoQueryWhenTextChanged) private var autoQueryWhenTextChanged
    @Default(.autoCopyFirstTranslatedText) private var autoCopyFirstTranslatedText

    @Default(.clearQueryWhenInputTranslate) private var clearInput
    @Default(.keepPrevResultWhenSelectTranslateTextIsEmpty) private var keepPrevResultWhenEmpty
    @Default(.selectQueryTextWhenWindowActivate) private var selectQueryTextWhenWindowActivate

    @Default(.joinHyphenatedWords) private var joinHyphenatedWords
    @Default(.replaceNewlineWithSpace) private var replaceNewlineWithSpace
    @Default(.automaticallyRemoveCodeCommentSymbols) private var automaticallyRemoveCodeCommentSymbols
    @Default(.automaticWordSegmentation) private var automaticWordSegmentation
}
