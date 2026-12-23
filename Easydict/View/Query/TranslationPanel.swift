//
//  TranslationPanel.swift
//  Easydict
//
//  Copyright © 2026 izual. All rights reserved.
//

import SwiftUI

// MARK: - QueryPanelModel

/// Explicit row measurements keep streaming growth anchored to the selected text.
@MainActor
@Observable
final class QueryPanelModel {
    // MARK: Lifecycle

    init(frame: CGRect, windowType: QueryWindowType) {
        self.width = frame.width
        self.windowType = windowType
        self.input = QueryInputView(frame: CGRect(x: 0, y: 0, width: frame.width - 28, height: 96))
        input.windowType = windowType
        updateShortcuts()
    }

    // MARK: Internal

    static let barHeight: CGFloat = 40
    static let languageHeight: CGFloat = 32
    static let inset: CGFloat = 10
    static let spacing: CGFloat = 8
    static let innerPadding: CGFloat = 4

    let input: QueryInputView
    weak var window: QueryWindow?
    var onResize: ((ResultGrowth) -> ())?
    var performAction: ((TitlebarQuickAction) -> ())?
    var selectLanguages: ((Language, Language) -> ())?
    var reverseLanguages: (() -> ())?
    var isPinned = false
    private(set) var shortcuts = (pin: "", google: "", eudic: "")
    private(set) var showsInput = true
    private(set) var showsLanguages = true
    private(set) var inputHeight: CGFloat = 0
    private(set) var cards: [ResultCardModel] = []
    private(set) var languages = LanguagePair()
    private(set) var locale = Locale.current

    var measuredHeight: CGFloat {
        let count = cards.count + (showsInput ? 1 : 0) + (showsLanguages ? 1 : 0)
        let gaps = CGFloat(max(0, count - 1)) * Self.spacing
        let editor = showsInput ? inputHeight + 2 * Self.innerPadding : 0
        let languageRow = showsLanguages ? Self.languageHeight : 0
        return Self.barHeight + editor + languageRow + gaps + cards.reduce(Self.inset) { $0 + $1.height }
    }

    func updateShortcuts() {
        let config = MyConfiguration.shared
        shortcuts = (config.pinShortcutString, config.googleShortcutString, config.eudicDictShortcutString)
    }

    func updateLanguages(_ model: QueryModel) {
        languages = LanguagePair(
            source: model.userSourceLanguage, target: model.userTargetLanguage,
            detected: model.queryFromLanguage, resolved: model.queryTargetLanguage
        )
    }

    func reload(_ rows: [ResultRowState], model: QueryModel) {
        let config = MyConfiguration.shared
        locale = Locale(identifier: I18nHelper.shared.localizeCode)
        showsInput = config.showInputTextField(key: .inputFieldCellVisible, windowType: windowType)
        showsLanguages = config.showInputTextField(key: .selectLanguageCellVisible, windowType: windowType)
        input.queryModel = model
        updateLanguages(model)
        let existing = Dictionary(uniqueKeysWithValues: cards.map { ($0.id, $0) })
        cards = rows.map { existing[ObjectIdentifier($0)] ?? ResultCardModel(row: $0) }
        remeasure(width: width)
    }

    func remeasure(width: CGFloat) {
        self.width = width
        if showsInput {
            inputHeight = input.heightOfQueryView(width: innerWidth)
        }
        for card in cards { card.refresh(width: innerWidth) }
        onResize?(.none)
    }

    func updateInput(height: CGFloat, growth: ResultGrowth) {
        guard showsInput, height.isFinite, height != inputHeight else { return }
        let grew = height > inputHeight
        inputHeight = height
        onResize?(grew ? growth : .none)
    }

    func refresh(_ row: ResultRowState, growth: ResultGrowth) {
        guard let card = cards.first(where: { $0.row === row }) else { return }
        let height = card.height
        card.refresh(width: innerWidth)
        onResize?(card.height > height ? growth : .none)
    }

    // MARK: Private

    private let windowType: QueryWindowType
    private var width: CGFloat

    private var innerWidth: CGFloat { max(1, width - 2 * (Self.inset + Self.innerPadding)) }
}

// MARK: - TranslationPanel

struct TranslationPanel: View {
    // MARK: Internal

    static let cornerRadius: CGFloat = 24

    let panel: QueryPanelModel

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: Self.cornerRadius, style: .continuous)
        VStack(spacing: 0) {
            QueryTitleBar(panel: panel)
                .frame(height: QueryPanelModel.barHeight)
                .background(Color.clear.contentShape(Rectangle()).gesture(WindowDragGesture()))
            ScrollView {
                VStack(spacing: QueryPanelModel.spacing) {
                    if panel.showsInput {
                        VStack(spacing: 0) {
                            NativeQueryView(view: panel.input)
                                .frame(height: max(0, panel.inputHeight - QueryInputView.toolbarHeight))
                            QueryInputToolbar(input: panel.input)
                                .frame(height: QueryInputView.toolbarHeight)
                        }
                        .padding(QueryPanelModel.innerPadding)
                        .querySurface()
                    }
                    if panel.showsLanguages {
                        LanguageBarView(panel: panel)
                            .frame(height: QueryPanelModel.languageHeight)
                            .querySurface()
                    }
                    ForEach(panel.cards) { card in
                        ResultCardView(card: card, panel: panel)
                            .querySurface()
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(.horizontal, QueryPanelModel.inset)
                .padding(.bottom, QueryPanelModel.inset)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background {
            if scheme == .light {
                shape.fill(.white.opacity(0.96)).allowsHitTesting(false)
            }
        }
        .glassEffect(.regular, in: shape)
        .environment(\.locale, panel.locale)
    }

    // MARK: Private

    @Environment(\.colorScheme) private var scheme
}

// MARK: - NativeQueryView

/// Keep the AppKit text system for marked text, contextual actions and math attachments.
struct NativeQueryView<Content: NSView>: NSViewRepresentable {
    let view: Content

    func sizeThatFits(_ proposal: ProposedViewSize, nsView: Content, context: Context) -> CGSize? {
        guard let width = proposal.width, let height = proposal.height else { return nil }
        return CGSize(width: width, height: height)
    }

    func makeNSView(context: Context) -> Content { view }
    func updateNSView(_ nsView: Content, context: Context) {}
}

// MARK: - QuerySurface

private struct QuerySurface: ViewModifier {
    // MARK: Internal

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: 9, style: .continuous)
        content
            .frame(maxWidth: .infinity)
            .background(scheme == .dark ? Color(white: 0.19) : Color(white: 239.0 / 255), in: shape)
    }

    // MARK: Private

    @Environment(\.colorScheme) private var scheme
}

extension View {
    func querySurface() -> some View { modifier(QuerySurface()) }
}
