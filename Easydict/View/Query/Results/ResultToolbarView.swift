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
            if let link = row.service.wordLink(row.result.queryModel), !link.isEmpty {
                QueryAction(.link, "open_web_link") { OpenLinkButton.open(link, in: panel.window) }
            }
            if row.showReplacement {
                QueryAction(.arrowForwardSquare, "replace_text") {
                    guard let text = row.result.translatedText, !text.isEmpty else { return }
                    panel.window?.replaceSelectedText(text)
                    row.onReplace?()
                }
                .disabled(!display.canPlay)
            }
            Spacer()
            if display.hasAnki {
                QueryAction(.plusRectangleOnRectangle, "anki.connect.add_button") {
                    row.addToAnki()
                }
                .disabled(card.addedToAnki)
            }
            if display.hasMarkdownToggle {
                QueryAction(.docRichtext, row.markdown ? "markdown.toggle.tooltip.on" : "markdown.toggle.tooltip.off") {
                    row.toggleMarkdown()
                }
                .opacity(row.markdown ? 1 : 0.45)
                .disabled(!display.canPlay)
            }
        }
        .buttonStyle(.plain)
        .foregroundStyle(.secondary)
        .padding(.horizontal, 7)
        .frame(height: Self.height)
    }
}
