//
//  TextEditorCell.swift
//  Easydict
//
//  Created by tisfeng on 2024/5/27.
//  Copyright © 2024 izual. All rights reserved.
//

import Defaults
import SwiftUI

// MARK: - TextEditorCell

struct TextEditorCell: View {
    // MARK: Lifecycle

    init(
        titleKey: LocalizedStringKey,
        storedValueKey: Defaults.Key<String>,
        placeholder: LocalizedStringKey,
        footnote: LocalizedStringKey? = nil
    ) {
        self.titleKey = titleKey
        self.placeholder = placeholder
        self.footnote = footnote
        _value = .init(storedValueKey)
    }

    // MARK: Internal

    var body: some View {
        VStack(alignment: .leading) {
            Text(titleKey)
            TextField(titleKey, text: $value, prompt: Text(placeholder), axis: .vertical)
                .labelsHidden()
                .lineLimit(3 ... 8)
            if let footnote {
                Text(footnote)
                    .foregroundStyle(.secondary)
                    .textSelection(.enabled)
            }
        }
    }

    // MARK: Private

    private let titleKey: LocalizedStringKey
    private let placeholder: LocalizedStringKey
    private let footnote: LocalizedStringKey?
    @Default private var value: String
}
