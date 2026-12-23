//
//  ResultToolbarView.swift
//  Easydict
//
//  Copyright © 2026 izual. All rights reserved.
//

import SFSafeSymbols
import SwiftUI

struct ResultToolbarView: View {
    static let height: CGFloat = 36

    let card: ResultCardModel
    let panel: QueryPanelModel
    let display: ResultPresentation

    var body: some View {
        let row = card.row
        HStack(spacing: 4) {
            QueryAction(card.playing ? .pauseCircle : .speakerWave2, card.playing ? "stop_play_audio" : "play_audio") {
                if card.playing { row.player.stop() } else { row.playTranslation() }
            }
            .disabled(!display.canPlay)
            QueryAction(.docOnDoc, "copy_text") {
                row.result.translatedText?.copyAndShowToast(true)
            }
            .disabled(!display.canCopy)
            Spacer()
        }
        .buttonStyle(.plain)
        .foregroundStyle(.secondary)
        .padding(.horizontal, 7)
        .frame(height: Self.height)
        .contentShape(Rectangle())
        .contextMenu {
            if let link = row.service.wordLink(row.result.queryModel), !link.isEmpty {
                Button("open_web_link") { OpenLinkButton.open(link, in: panel.window) }
            }
            if row.showReplacement {
                Button("replace_text") {
                    guard let text = row.result.translatedText, !text.isEmpty else { return }
                    panel.window?.replaceSelectedText(text)
                    row.onReplace?()
                }
                .disabled(!display.canPlay)
            }
            if display.hasMarkdownToggle {
                Button(LocalizedStringKey(row
                        .markdown ? "markdown.toggle.tooltip.on" : "markdown.toggle.tooltip.off")) {
                    row.toggleMarkdown()
                }
                .disabled(!display.canPlay)
            }
        }
    }
}
