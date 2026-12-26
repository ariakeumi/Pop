//
//  SecureTextField.swift
//  Easydict
//
//  Created by phlpsong on 2024/1/28.
//  Copyright © 2024 izual. All rights reserved.
//

import SFSafeSymbols
import SwiftUI

// MARK: - SecureTextField

struct SecureTextField: View {
    // MARK: Internal

    let title: LocalizedStringKey
    let placeholder: String

    @Binding var text: String
    @State var showText: Bool = false

    var body: some View {
        HStack {
            if showText {
                TextField(title, text: $text, prompt: Text(verbatim: placeholder))
            } else {
                SecureField(title, text: $text, prompt: Text(verbatim: placeholder))
            }
            Toggle(isOn: $showText) {
                Label("setting.service.reveal", systemSymbol: showText ? .eyeSlash : .eye)
            }
            .toggleStyle(.button)
            .labelStyle(.iconOnly)
            .help("setting.service.reveal")
        }
        .onChange(of: scenePhase) {
            if scenePhase != .active { showText = false }
        }
    }

    // MARK: Private

    @Environment(\.scenePhase) private var scenePhase
}

// MARK: - SecureInput_Previews

struct SecureInput_Previews: PreviewProvider {
    static var previews: some View {
        Group {
            SecureTextField(
                title: "caiyun_translate",
                placeholder: String(localized: "service.configuration.input.placeholder"),
                text: .constant("1234567")
            )
            .padding()
            .previewLayout(.fixed(width: 400, height: 100))

            SecureTextField(
                title: "caiyun_translate",
                placeholder: String(localized: "service.configuration.input.placeholder"),
                text: .constant("")
            )
            .padding()
            .preferredColorScheme(.dark)
            .previewLayout(.fixed(width: 400, height: 100))
        }
    }
}
