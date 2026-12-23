//
//  QueryEditor.swift
//  Easydict
//
//  Copyright © 2026 izual. All rights reserved.
//

import AppKit

/// Handles native text editing, including input methods and the plain-text paste policy.
final class QueryEditor: QueryMenuTextView {
    // MARK: Lifecycle

    override convenience init(frame frameRect: NSRect) {
        self.init(usingTextLayoutManager: true)
        frame = frameRect
    }

    override init(frame frameRect: NSRect, textContainer: NSTextContainer?) {
        super.init(frame: frameRect, textContainer: textContainer)
        alignment = .natural
        textContainerInset = .zero
        font = .systemFont(ofSize: 14)
        isAutomaticLinkDetectionEnabled = true
        let checks: NSTextCheckingResult.CheckingType = [
            .orthography, .grammar, .date, .address, .link, .quote, .replacement,
            .correction, .phoneNumber, .transitInformation,
        ]
        enabledTextCheckingTypes = checks.rawValue
        updateParagraphStyle()
        updateColors()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { nil }

    // MARK: Internal

    var pasteTextBlock: ((String) -> ())?
    var updateTextBlock: ((String) -> ())?

    var customParagraphSpacing: CGFloat = 0 {
        didSet { updateParagraphStyle() }
    }

    override func paste(_ sender: Any?) {
        pasteAsPlainText(sender)
        pasteTextBlock?(string)
    }

    override func pasteAsPlainText(_ sender: Any?) {
        let board = NSPasteboard.general
        let plainText = board.string(forType: .string)
            ?? (board.readObjects(forClasses: [NSAttributedString.self])?.first as? NSAttributedString)?.string
        guard let content = plainText?.trim() else { return }
        let range = selectedRange()
        let replacesAll = range.length == string.utf16.count
        insertText(content, replacementRange: range)
        if replacesAll {
            updateParagraphStyle()
            updateTextBlock?(string)
        }
    }

    override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()
        updateColors()
    }

    /// Explicitly clearing or replacing the editor ends any active input method composition.
    func replaceInput(_ text: String) {
        if hasMarkedText() {
            unmarkText()
            inputContext?.discardMarkedText()
        }
        string = text
    }

    func updateTextAndParagraphStyle(_ text: String) {
        replaceInput(text)
        updateParagraphStyle()
        updateTextBlock?(text)
    }

    // MARK: Private

    private func updateColors() {
        drawsBackground = false
        textColor = queryColors.text
    }

    private func updateParagraphStyle() {
        let style = NSMutableParagraphStyle()
        style.lineSpacing = 4
        style.lineHeightMultiple = 1
        style.lineBreakMode = .byWordWrapping
        style.paragraphSpacing = customParagraphSpacing
        defaultParagraphStyle = style
        if let storage = textStorage, storage.length > 0 {
            storage.addAttribute(.paragraphStyle, value: style, range: NSRange(location: 0, length: storage.length))
        }
        needsDisplay = true
    }
}
