//
//  ResultCardView.swift
//  Easydict
//
//  Copyright © 2026 izual. All rights reserved.
//

import SwiftUI

// MARK: - ResultCardModel

/// Each service owns one renderer. Stream updates invalidate only its card.
@MainActor
@Observable
final class ResultCardModel: Identifiable {
    // MARK: Lifecycle

    init(row: ResultRowState) {
        self.row = row
        self.id = ObjectIdentifier(row)
        self.playing = row.player.isPlaying
        row.player.playingBlock = { [weak self] in self?.playing = $0 }
    }

    // MARK: Internal

    nonisolated let id: ObjectIdentifier
    let row: ResultRowState
    private(set) var presentation: ResultPresentation?
    private(set) var content: ResultContentView?
    private(set) var contentHeight: CGFloat = 0
    private(set) var playing: Bool
    private(set) var busy = false
    private(set) var addedToAnki = false
    private(set) var warning = false
    private(set) var canStop = false
    private(set) var canRetry = false

    var height: CGFloat {
        guard presentation != nil else { return ResultHeaderView.height }
        return ResultHeaderView.height + contentHeight + ResultToolbarView.height
    }

    func refresh(width: CGFloat) {
        row.synchronize()
        let result = row.result
        let streaming = row.service.isStream()
        let kind = result.error?.type
        busy = result.isLoading
        addedToAnki = row.addedToAnki
        warning = !busy && !result.isCombinedOCRFailure && !result.hasTranslatedResult &&
            (kind == .unsupportedLanguage || kind == .unsupportedQueryType || (kind == .noResult && !streaming))
        canStop = streaming &&
            (result.isCombinedOCRInProgress || result.hasTranslatedResult && !result.isStreamFinished)
        canRetry = !canStop && result.error != nil && !result.isWarningErrorType
        guard row.showsContent else {
            if !result.hasShowingResult { content = nil }
            presentation = nil
            contentHeight = 0
            return
        }
        let display = ResultPresentation(row)
        let renderer = content ?? ResultContentView(frame: .zero)
        contentHeight = renderer.display(display, for: row, width: width)
        content = renderer
        presentation = display
    }
}

// MARK: - ResultCardView

struct ResultCardView: View {
    let card: ResultCardModel
    let panel: QueryPanelModel

    var body: some View {
        VStack(spacing: 0) {
            ResultHeaderView(card: card)
            if let content = card.content, let display = card.presentation {
                NativeQueryView(view: content)
                    .id(ObjectIdentifier(content))
                    .frame(height: card.contentHeight)
                    .padding(.horizontal, QueryPanelModel.innerPadding)
                ResultToolbarView(card: card, panel: panel, display: display)
            }
        }
    }
}
