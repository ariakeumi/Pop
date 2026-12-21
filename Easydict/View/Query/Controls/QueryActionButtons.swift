//
//  QueryActionButtons.swift
//  Easydict
//
//  Copyright © 2026 izual. All rights reserved.
//

import AppKit
import SFSafeSymbols

// MARK: - AudioButton

final class AudioButton: QueryButton {
    // MARK: Lifecycle

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        clickBlock = { [weak self] _ in
            guard let self else { return }
            if audioPlayer?.isPlaying == true {
                audioPlayer?.stop()
            } else {
                playAudioBlock?()
            }
        }
        updatePlayback()
    }

    // MARK: Internal

    var playAudioBlock: (() -> ())?

    var audioPlayer: PronunciationPlayer? {
        didSet {
            guard oldValue !== audioPlayer else { return }
            audioPlayer?.playingBlock = { [weak self, weak current = audioPlayer] _ in
                guard self?.audioPlayer === current else { return }
                self?.updatePlayback()
            }
            updatePlayback()
        }
    }

    override func updateAppearance() {
        super.updateAppearance()
        updatePlayback()
    }

    // MARK: Private

    private func updatePlayback() {
        let playing = audioPlayer?.isPlaying == true
        let icon = playing ? NSImage.querySymbol(.pauseCircle) : NSImage(named: "audio")
        image = icon?.imageWithTintColor(queryColors.tint)
        toolTip = playing ? NSLocalizedString("stop_play_audio", comment: "") : NSLocalizedString(
            "play_audio",
            comment: ""
        )
    }
}

// MARK: - WordButton

final class WordButton: QueryButton {
    override var title: String {
        get { attributedTitle.string }
        set {
            attributedTitle = NSAttributedString(string: newValue, attributes: [
                .font: NSFont.systemFont(ofSize: fontSize), .foregroundColor: QueryColors.link,
            ])
            sizeToFit()
            setFrameSize(intrinsicContentSize)
        }
    }

    override var intrinsicContentSize: NSSize {
        let size = super.intrinsicContentSize
        return NSSize(width: size.width + expandValue, height: size.height + expandValue)
    }

    let expandValue: CGFloat = 5
    var fontSize: CGFloat = 14

    var openURL: String? {
        didSet {
            guard let openURL, openURL.isURL(), let url = URL(string: openURL) else { return }
            clickBlock = { _ in NSWorkspace.shared.open(url) }
        }
    }
}

// MARK: - OpenLinkButton

enum OpenLinkButton {
    static let google = "https://www.google.com/search?q=%@"
    static let eudic = "eudic://dict/%@"

    @MainActor
    static func open(_ link: String, in window: QueryWindow?) {
        guard let window else { return }
        let query = window.controller.session.model.inputText.trim()
        guard let url = Self.destination(link, query: query), NSWorkspace.shared.open(url) else { return }
        if !window.isPinned {
            QueryWindowManager.shared.close(window)
        }
    }

    static func destination(_ link: String, query: String) -> URL? {
        if link == google, let url = query.detectLink() { return url }
        let encoded = query.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
        let value = link.replacingOccurrences(of: "{Query}", with: encoded)
            .replacingOccurrences(of: "%@", with: encoded)
        return value.detectLink() ?? URL(string: value)
    }
}

// MARK: - Selected text replacement

extension QueryWindow {
    func replaceSelectedText(_ text: String) {
        QueryWindowManager.shared.activeLastFrontmostApplication()
        let app = NSWorkspace.shared.frontmostApplication
        AnalyticsService.logEvent(withName: "replace_selected_text", parameters: [
            "floating_window_type": windowType.rawValue,
            "app_name": app?.localizedName ?? "",
            "bundle_id": app?.bundleIdentifier ?? "",
            "text_length": AnalyticsService.textLengthRange(text),
            "use_compatibility_mode": MyConfiguration.shared.enableCompatibilityReplace,
        ])
        Task { await SystemUtility.shared.insertText(text) }
    }
}
