//
//  QueryInputToolbar.swift
//  Easydict
//
//  Copyright © 2026 izual. All rights reserved.
//

import SFSafeSymbols
import SwiftUI

// MARK: - QueryInputControls

@MainActor
@Observable
final class QueryInputControls {
    var playing = false
    var canPreview = false
    var previewing = false
    var clearButtonHidden = true
    var canChoose = true
    var showAuto = false
    var detected: Language = .auto
}

// MARK: - QueryInputToolbar

struct QueryInputToolbar: View {
    let input: QueryInputView

    var body: some View {
        let state = input.controls
        HStack(spacing: 4) {
            QueryAction(
                state.playing ? .pauseCircle : .speakerWave2,
                state.playing ? "stop_play_audio" : "play_audio",
                shortcut: "⌘S"
            ) {
                input.playAudioBlock?(input.textView.string)
            }
            QueryAction(.docOnDoc, "copy_text", shortcut: "⇧⌘C") {
                input.copyTextBlock?(input.textView.string)
            }
            if state.canPreview {
                QueryAction(
                    .docRichtext,
                    state.previewing ? "query.formula.edit_source" : "query.formula.show_preview"
                ) {
                    input.toggleFormulaPreview()
                }
                .opacity(state.previewing ? 1 : 0.45)
            }
            if state.detected != .auto || state.showAuto {
                Menu {
                    ForEach(Language.allCases.filter { $0 != .auto }, id: \.rawValue) { language in
                        Button { input.chooseLanguage(language) } label: {
                            Text(verbatim: "\(language.flagEmoji) \(language.localizedName)")
                        }
                    }
                } label: {
                    Text(verbatim: NSLocalizedString("detected", comment: "") + " " + state.detected.localizedName)
                        .font(.caption)
                }
                .menuStyle(.borderlessButton)
                .menuIndicator(.hidden)
                .fixedSize()
                .padding(.horizontal, 7)
                .frame(height: 21)
                .background(.tint.opacity(0.09), in: Capsule())
                .disabled(!state.canChoose)
            }
            Spacer(minLength: 0)
            if !state.clearButtonHidden {
                QueryAction(.xmarkCircleFill, "clear_all", shortcut: "⇧⌘K") {
                    input.clearBlock?(input.textView.string)
                }
            }
        }
        .buttonStyle(.plain)
        .foregroundStyle(.secondary)
        .padding(.horizontal, 3)
    }
}

// MARK: - QueryAction

struct QueryAction: View {
    // MARK: Lifecycle

    init(_ icon: SFSymbol, _ key: String, shortcut: String = "", run: @escaping () -> ()) {
        self.icon = icon
        self.title = NSLocalizedString(key, comment: "")
        self.shortcut = shortcut
        self.run = run
    }

    // MARK: Internal

    var body: some View {
        Button(action: run) {
            Image(systemSymbol: icon)
                .font(.system(size: 14))
                .frame(width: 28, height: 28)
                .contentShape(Rectangle())
        }
        .accessibilityLabel(title)
        .help(shortcut.isEmpty ? title : "\(title)  \(shortcut)")
    }

    // MARK: Private

    private let icon: SFSymbol
    private let title: String
    private let shortcut: String
    private let run: () -> ()
}
