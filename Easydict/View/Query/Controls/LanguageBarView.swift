//
//  LanguageBarView.swift
//  Easydict
//
//  Copyright © 2026 izual. All rights reserved.
//

import SFSafeSymbols
import SwiftUI

// MARK: - LanguagePair

struct LanguagePair: Equatable {
    var source: Language = .auto
    var target: Language = .auto
    var detected: Language = .auto
    var resolved: Language = .auto
}

// MARK: - LanguageBarView

struct LanguageBarView: View {
    // MARK: Internal

    let panel: QueryPanelModel

    var body: some View {
        HStack(spacing: 4) {
            selector(target: false)
            Button { panel.reverseLanguages?() } label: {
                Image(systemSymbol: .arrowLeftArrowRight)
                    .foregroundStyle(.secondary)
                    .frame(width: 26, height: 26)
            }
            .help(Text("toggle_languages"))
            .accessibilityLabel(Text("toggle_languages"))
            selector(target: true)
        }
        .lineLimit(1)
        .padding(.horizontal, 9)
        .buttonStyle(.plain)
        .font(.system(size: 13, weight: .medium))
    }

    // MARK: Private

    private func selector(target: Bool) -> some View {
        let pair = panel.languages
        let selected = target ? pair.target : pair.source
        let actual = selected == .auto ? (target ? pair.resolved : pair.detected) : selected
        return Menu {
            ForEach(Language.allCases, id: \.rawValue) { language in
                Button {
                    guard selected != language else { return }
                    if target {
                        MyConfiguration.shared.toLanguage = language
                        panel.selectLanguages?(pair.source, language)
                    } else {
                        MyConfiguration.shared.fromLanguage = language
                        panel.selectLanguages?(language, pair.target)
                    }
                } label: {
                    let title = "\(language.flagEmoji) \(name(language, target: target))"
                    if selected == language {
                        Label { Text(verbatim: title) } icon: { Image(systemSymbol: .checkmark) }
                    } else {
                        Text(verbatim: title)
                    }
                }
            }
        } label: {
            Text(verbatim: "\(actual.flagEmoji) \(name(actual, target: target))")
                .truncationMode(.tail)
        }
        .frame(maxWidth: .infinity)
        .menuIndicator(.visible)
        .menuStyle(.borderlessButton)
        .help(name(selected, target: target))
    }

    private func name(_ language: Language, target: Bool) -> String {
        if target, language == .auto, I18nHelper.shared.isSimplifiedChineseLocalize { return "自动选择" }
        return language.localizedName
    }
}
