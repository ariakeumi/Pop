//
//  AppleSpeechService.swift
//  Easydict
//
//  Created by tisfeng on 2025/6/21.
//  Copyright © 2025 izual. All rights reserved.
//

import AppKit
import AVFoundation
import Foundation

// MARK: - AppleSpeechService

public class AppleSpeechService {
    // MARK: Public

    /// Play text using system speech synthesizer
    public func playAudio(
        text: String,
        language: Language,
        completion: @escaping (Error?) -> ()
    )
        -> AVSpeechSynthesizer? {
        let synthesizer = AVSpeechSynthesizer()
        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = preferredVoiceIdentifier(from: availableVoices(for: language))
            .flatMap { AVSpeechSynthesisVoice(identifier: $0) }
            ?? AVSpeechSynthesisVoice(language: localeIdentifier(for: language))
        if language == .english { utterance.rate = AVSpeechUtteranceDefaultSpeechRate * 0.9 }
        synthesizer.speak(utterance)
        completion(nil)
        return synthesizer
    }

    public func availableVoices(for language: Language) -> [String] {
        let locale = localeIdentifier(for: language)
        return AVSpeechSynthesisVoice.speechVoices().filter { $0.language == locale }.map(\.identifier)
    }

    // MARK: Internal

    func preferredVoiceIdentifier(from voiceIds: [String]) -> String? {
        var bestVoice: (id: String, priority: Int)?

        for voiceId in voiceIds {
            let priority = voicePriority(for: voiceId)

            if let currentBest = bestVoice {
                if priority > currentBest.priority {
                    bestVoice = (id: voiceId, priority: priority)
                }
            } else {
                bestVoice = (id: voiceId, priority: priority)
            }
        }

        return bestVoice?.id
    }

    func voicePriority(for voiceId: String) -> Int {
        if voiceId.contains("premium") {
            return 3
        }
        if voiceId.contains("enhanced") {
            return 2
        }
        if voiceId.contains("compact") {
            return 1
        }
        return 0
    }

    // MARK: Private

    private func localeIdentifier(for language: Language) -> String {
        (AppleLanguageMapper.shared.supportedLanguages[language] ?? "en_US").replacingOccurrences(of: "_", with: "-")
    }
}
