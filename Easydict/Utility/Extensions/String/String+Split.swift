//
//  String+Split.swift
//  Easydict
//
//  Created by tisfeng on 2023/10/12.
//  Copyright © 2023 izual. All rights reserved.
//

import Foundation

// MARK: - String Splitting Extensions

extension String {
    // MARK: Public Methods

    /// Split camel case text by adding spaces before uppercase letters
    ///
    /// Examples:
    /// - "anchoredDraggableState" -> "anchored Draggable State"
    /// - "AnchoredDraggableState" -> "Anchored Draggable State"
    /// - "GetHTTP" -> "Get HTTP"
    /// - "GetHTTPCode" -> "Get HTTP Code"
    func splitCamelCaseText() -> String {
        var outputText = ""

        outputText.reserveCapacity(utf8.count)
        var previous: Character?
        var cursor = startIndex

        while cursor < endIndex {
            let character = self[cursor]
            formIndex(after: &cursor)

            if let previous, isUppercaseChar(character),
               isLowercaseChar(previous) || (cursor < endIndex && isLowercaseChar(self[cursor])) {
                outputText.append(" ")
            }
            outputText.append(character)
            previous = character
        }

        return outputText
    }

    /// Split snake case text by replacing underscores with spaces
    ///
    /// Example:
    /// - "anchored_draggable_state" -> "anchored draggable state"
    func splitSnakeCaseText() -> String {
        replacingOccurrences(of: "_", with: " ")
    }

    // MARK: Private Methods

    /// Check if a character is uppercase letter
    private func isUppercaseChar(_ character: Character) -> Bool {
        character.unicodeScalars.allSatisfy { CharacterSet.uppercaseLetters.contains($0) }
    }

    /// Check if a character is lowercase letter
    private func isLowercaseChar(_ character: Character) -> Bool {
        character.unicodeScalars.allSatisfy { CharacterSet.lowercaseLetters.contains($0) }
    }
}
