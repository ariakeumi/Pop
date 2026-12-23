//
//  QueryViewController.swift
//  Easydict
//
//  Copyright © 2026 izual. All rights reserved.
//

import AppKit
import Combine
import SwiftUI

/// Connects the nonactivating panel and its SwiftUI content to one query session.
final class QueryViewController: NSViewController {
    // MARK: Lifecycle

    convenience init(windowType: QueryWindowType) {
        let services = LocalStorage.shared().enabledServices(windowType)
        self.init(session: QuerySession(windowType: windowType, services: services))
    }

    init(session: QuerySession) {
        self.session = session
        let type = session.windowType
        self.panel = QueryPanelModel(frame: QueryWindowMetrics.shared.frame(for: type), windowType: type)
        self.layout = QueryWindowLayout(panel: panel)
        super.init(nibName: nil, bundle: nil)
        panel.performAction = { [weak self] in self?.receiveTitlebarAction($0) }
        bindSession()
        bindInput()
        observeConfiguration()
        reload()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { nil }

    // MARK: Internal

    let session: QuerySession
    let panel: QueryPanelModel

    weak var baseQueryWindow: QueryWindow? {
        didSet {
            layout.window = baseQueryWindow
            panel.window = baseQueryWindow
            session.screen = baseQueryWindow?.screen
        }
    }

    override func loadView() {
        let host = NSView(frame: QueryWindowMetrics.shared.frame(for: session.windowType))
        // Clip the backing layer as well as the glass during animated panel resizes.
        host.wantsLayer = true
        host.layer?.cornerCurve = .continuous
        host.layer?.cornerRadius = TranslationPanel.cornerRadius
        host.layer?.masksToBounds = true
        view = host
    }

    override func viewWillAppear() {
        super.viewWillAppear()
        if needsResultViews { reload() }
        if content == nil {
            let host = NSHostingView(rootView: TranslationPanel(panel: panel))
            host.sizingOptions = []
            host.frame = view.bounds
            host.autoresizingMask = [.width, .height]
            view.addSubview(host)
            content = host
        }
        layout.apply(animated: false)
        AnalyticsService.logWindowAppear(session.windowType)
    }

    func windowDidResize() { layout.windowDidResize() }

    func reset() {
        session.clear()
        reload()
        layout.apply(animated: false)
    }

    func startQueryText(_ text: String?, actionType: ActionType) {
        guard let text else { return }
        session.screen = baseQueryWindow?.screen
        session.start(text, action: actionType)
    }

    func startOCRImage(_ image: NSImage, actionType: ActionType, autoQuery: Bool, captureScreen: NSScreen?) {
        session.screen = captureScreen ?? baseQueryWindow?.screen
        session.recognize(image, action: actionType, autoQuery: autoQuery)
    }

    func clearInput() { session.clearInput() }
    func clearAll() { session.clear() }
    func cancelAutoQuery() { panel.input.cancelAutoQuery() }
    func togglePlayQueryText() { session.toggleAudio() }
    func toggleTranslationLanguages() { session.reverse() }
    func copyQueryText() { model.inputText.copyAndShowToast(true) }
    func copyFirstTranslatedText() { session.results.first?.result.translatedText?.copyAndShowToast(true) }

    func focusInputTextView() {
        guard let window = baseQueryWindow else { return }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) { [weak self, weak window] in
            guard let self, let window, panel.input.window === window else { return }
            let text = panel.input.visibleTextView
            window.makeFirstResponder(text)
            if MyConfiguration.shared.selectQueryTextWhenWindowActivate, text === panel.input.textView {
                text.setSelectedRange(NSRange(location: 0, length: text.string.utf16.count))
            }
        }
    }

    func updateQueryTextAndParagraphStyle(_ text: String, actionType: ActionType) {
        if actionType != .ocrQuery, actionType != .pasteboardOCR, actionType != .screenshotOCR {
            session.detector.cancelOCR()
            panel.input.startLoadingAnimation(false)
            panel.input.resetFormulaPreview()
            model.ocrImage = nil
        }
        model.actionType = actionType
        panel.input.textView.updateTextAndParagraphStyle(text)
        focusInputTextView()
    }

    func receiveTitlebarAction(_ action: TitlebarQuickAction) {
        switch action {
        case .addFavorite:
            QueryRecordManager.shared.addFavorite(for: model, result: session.results.currentTranslation)
        case .wordsSegmentation: session.edit(model.inputText.segmentWords())
        case .removeCommentBlockSymbols: session.edit(model.inputText.removingCommentBlockSymbols())
        case .replaceNewlineWithSpace: session.edit(model.inputText.replacingNewlinesWithWhitespace())
        }
    }

    /// Retain the query session for reopen, but release rendered text and result controls.
    func discardResultViews() {
        content?.removeFromSuperview()
        content = nil
        needsResultViews = true
        panel.reload([], model: model)
    }

    // MARK: Private

    private let layout: QueryWindowLayout
    private var inputGrowth: ResultGrowth = .none
    private var subscriptions = Set<AnyCancellable>()

    private weak var content: NSHostingView<TranslationPanel>?
    private var needsResultViews = false

    private var model: QueryModel { session.model }

    private func bindSession() {
        session.results.onReload = { [weak self] in self?.reload() }
        session.results.onRefresh = { [weak self] row, growth in
            self?.panel.refresh(row, growth: growth)
        }
        session.onToggle = { [weak self] in self?.layout.apply() }
        session.onReset = { [weak self] resetPreview in
            self?.layout.reset()
            if resetPreview { self?.panel.input.resetFormulaPreview() }
            self?.panel.input.cancelAutoQuery()
        }
        session.onLoading = { [weak self] loading in self?.panel.input.startLoadingAnimation(loading) }
        session.onInput = { [weak self] growth in self?.updateInput(growth) }
        session.onOCRText = { [weak self] growth, final in
            guard let self else { return }
            updateInput(growth)
            inputGrowth = growth
            if final {
                updateQueryTextAndParagraphStyle(model.inputText, actionType: model.actionType)
                panel.input.highlightAllLinks()
            }
            panel.input.enableStreamingFormulaPreview()
            inputGrowth = .none
        }
    }

    private func bindInput() {
        let input = panel.input
        input.controls.playing = session.player.isPlaying
        session.player.playingBlock = { [weak input] in input?.controls.playing = $0 }
        input.updateInputTextBlock = { [weak self] text, height in
            guard let self else { return }
            session.edit(text)
            panel.updateInput(height: height, growth: inputGrowth)
        }
        input.enterActionBlock = { [weak self] text in
            guard let self else { return }
            startQueryText(text, actionType: model.actionType)
        }
        input.pasteTextBlock = { [weak self] text in
            guard let self, MyConfiguration.shared.autoQueryPastedText else { return }
            startQueryText(text, actionType: model.actionType)
        }
        input.playAudioBlock = { [weak self] _ in self?.togglePlayQueryText() }
        input.copyTextBlock = { $0.copyAndShowToast(true) }
        input.clearBlock = { [weak self] _ in self?.clearAll() }
        input.selectedLanguageBlock = { [weak self] language in
            guard let self, model.detectedLanguage != language else { return }
            let previous = model.detectedLanguage
            session.retry(language: language)
            panel.updateLanguages(model)
            AnalyticsService.logEvent(withName: "change_detected_language", parameters: [
                "autoDetect": previous.rawValue, "userSelect": language.rawValue,
            ])
        }
        panel.selectLanguages = { [weak self] source, target in
            guard let self else { return }
            model.userSourceLanguage = source
            model.userTargetLanguage = target
            session.retry(language: .auto)
        }
        panel.reverseLanguages = { [weak self] in self?.session.reverse() }
    }

    private func updateInput(_ growth: ResultGrowth) {
        inputGrowth = growth
        panel.input.controls.clearButtonHidden = model.inputText.isEmpty && !session.results.rows
            .contains(where: \.isExpanded)
        panel.input.queryModel = model
        panel.updateLanguages(model)
        inputGrowth = .none
    }

    private func reload() {
        needsResultViews = false
        panel.reload(session.results.rows, model: model)
        updateInput(.none)
    }

    private func observeConfiguration() {
        let center = NotificationCenter.default
        for name in [Notification.Name.didChangeFontSize, .languagePreferenceChanged, .didChangeWindowConfiguration] {
            center.publisher(for: name).receive(on: DispatchQueue.main).sink { [weak self] note in
                guard let self else { return }
                if let info = note.object as? UpdateNotificationInfo, info.windowType != session.windowType { return }
                reload()
            }.store(in: &subscriptions)
        }
        center.publisher(for: .maxWindowHeightSettingsChanged).receive(on: DispatchQueue.main)
            .sink { [weak self] _ in self?.layout.schedule() }.store(in: &subscriptions)
        center.publisher(for: .serviceHasUpdated).receive(on: DispatchQueue.main)
            .sink { [weak self] note in self?.servicesChanged(note) }.store(in: &subscriptions)
    }

    private func servicesChanged(_ note: Notification) {
        let info = note.userInfo
        let autoQuery = info?[UserInfoKey.autoQuery] as? Bool ?? false
        if let identifier = info?[UserInfoKey.serviceType] as? String, !identifier.isEmpty {
            session.results.update(identifier, autoQuery: autoQuery)
            return
        }
        let type = QueryWindowType(rawValue: info?[UserInfoKey.windowType] as? Int ?? QueryWindowType.none.rawValue)
        guard type == session.windowType || type == QueryWindowType.none else { return }
        let services = LocalStorage.shared().enabledServices(session.windowType)
        if type == session.windowType, !autoQuery {
            let current = session.results.services.map { $0.serviceTypeWithUniqueIdentifier() }
            let updated = services.map { $0.serviceTypeWithUniqueIdentifier() }
            guard current != updated else { return }
            // Standalone OCR owns no result row. Reordering translators must not cancel it.
            if session.detector.isPerformingStandaloneOCR, Set(current) == Set(updated) {
                session.results.install(services)
                return
            }
        }
        session.reload(services, autoQuery: autoQuery)
    }
}
