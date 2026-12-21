//
//  ResultRowState.swift
//  Easydict
//
//  Copyright © 2026 izual. All rights reserved.
//

import AppKit
import Defaults

/// Window-local state for a service. Table rows may be recycled while a query is still running.
@MainActor
final class ResultRowState {
    // MARK: Lifecycle

    init(service: QueryService, onlyService: Bool) {
        self.service = service
        self.onlyService = onlyService
        if service.result == nil { service.resetServiceResult() }
        synchronize()
    }

    // MARK: Internal

    let service: QueryService
    var onChange: (() -> ())?
    var onQuery: ((String) -> ())?
    var onReplace: (() -> ())?
    var onRetry: (() -> ())?
    var onToggle: (() -> ())?
    var isExpanded = false
    private(set) var wasManuallyExpanded = false
    var height: CGFloat = ResultCardView.headerHeight
    private(set) var showReplacement = false
    private(set) var addedToAnki = false
    let player = PronunciationPlayer()

    var result: QueryResult { service.result }

    var markdown: Bool { markdownOverride ?? Defaults[.enableMarkdownRendering] }
    var showsContent: Bool {
        isExpanded && result.hasShowingResult
    }

    /// Services can reset and reuse the same result object even for identical queries.
    func synchronize() {
        let current = service.updateResultLock.withLock { result.revision }
        guard revision != current || boundResult !== result else { return }
        revision = current
        didProcessCompletion = false
        boundResult = result
        stopPlayback()
        isExpanded = false
        wasManuallyExpanded = false
        height = ResultCardView.headerHeight
        markdownOverride = nil
        addedToAnki = false
        let actions: [ActionType] = [.autoSelectQuery, .shortcutQuery, .invokeQuery]
        showReplacement = actions.contains(result.queryModel.actionType) && EventMonitor.shared.isSelectedTextEditable
    }

    func beginRequest() {
        didProcessCompletion = false
        isExpanded = true
        result.queryText = service.queryModel.queryText
        result.isLoading = true
    }

    /// Queued stream callbacks share one mutable result and can all observe its final state.
    func consumeCompletion() -> Bool {
        guard !didProcessCompletion, !service.isStream() || result.isStreamFinished,
              result.error == nil, !result.isCombinedOCRFailure else { return false }
        didProcessCompletion = true
        return true
    }

    func toggle() {
        synchronize()
        guard result.isCombinedOCRInProgress || result.hasShowingResult || !result.queryModel.queryText.isEmpty
        else { return }
        isExpanded.toggle()
        if isExpanded {
            wasManuallyExpanded = true
        } else {
            stopPlayback()
        }
        onToggle?()
    }

    func stop() {
        result.queryModel.stopServiceRequest(result.serviceTypeWithUniqueIdentifier)
        result.isStreamFinished = true
        result.isLoading = false
        onChange?()
    }

    func disableReplacement() {
        showReplacement = false
    }

    func toggleMarkdown() {
        markdownOverride = !markdown
        onChange?()
    }

    func playTranslation() {
        guard let text = result.translatedText, !text.isEmpty else { return }
        let language = service.serviceType() == .openAI ? result.to : AppleService.shared.detectTextSync(text)
        let config = MyConfiguration.shared
        let accent = language == .english ? (config.pronunciation == .uk ? "uk" : "us") : nil
        let tts = QueryServiceFactory.shared.service(withTypeId: config.defaultTTSServiceType.rawValue)
        player.play(text, language: language, accent: accent, service: tts)
    }

    func pronounce(_ item: WordPhonetic, with player: PronunciationPlayer) {
        if pronunciation !== player { pronunciation?.stop() }
        pronunciation = player
        player.play(item, service: service)
    }

    func stopPlayback() {
        player.stop()
        pronunciation?.stop()
        pronunciation = nil
    }

    func addToAnki() {
        guard !addedToAnki else { return }
        addedToAnki = true
        let point = NSEvent.mouseLocation
        AnkiConnectClient.shared.addNote(with: result) { [weak self, weak result, revision] success, message in
            if let self, result === self.result, revision == self.revision, isCurrent {
                addedToAnki = success
                onChange?()
            }
            AppToast.banner(message, kind: success ? .success : .error, near: point)
        }
    }

    func copyWhenReady() {
        synchronize()
        if let text = result.translatedText, !text.isEmpty {
            text.copyToPasteboard()
        }
    }

    // MARK: Private

    private let onlyService: Bool
    private var didProcessCompletion = false
    private var revision: UInt?
    private weak var boundResult: QueryResult?
    private var markdownOverride: Bool?
    private var pronunciation: PronunciationPlayer?

    private var isCurrent: Bool {
        boundResult === result && service.updateResultLock.withLock { revision == result.revision }
    }
}
