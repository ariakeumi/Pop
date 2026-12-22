//
//  ScreenshotTab.swift
//  Easydict
//
//  Created by tisfeng on 2026/12/10.
//  Copyright © 2026 izual. All rights reserved.
//

import Defaults
import SwiftUI

// MARK: - OCRServiceTab

struct OCRServiceTab: View {
    // MARK: Internal

    var body: some View {
        Form {
            Section {
                Picker("setting.advance.ocr_service", selection: $ocrServiceID) {
                    Text("setting.advance.ocr_service.apple").tag(ServiceType.apple.rawValue)
                    ForEach(CloudOCRProvider.allCases, id: \.self) { provider in
                        Text(provider.title).tag(provider.rawValue)
                    }
                    ForEach(DetectManager.ocrServiceIDs, id: \.self) { identifier in
                        if let metadata = QueryServiceFactory.shared.metadata(withTypeId: identifier) {
                            Text(metadata.title).tag(identifier)
                        }
                    }
                }
                .onAppear {
                    if CloudOCRProvider(rawValue: ocrServiceID) == nil,
                       !DetectManager.ocrServiceIDs.contains(ocrServiceID) {
                        ocrServiceID = ServiceType.apple.rawValue
                    }
                }

                switch CloudOCRProvider(rawValue: ocrServiceID) {
                case .baidu:
                    SecureField("API Key", text: $baiduOCRAPIKey)
                    SecureField("Secret Key", text: $baiduOCRSecretKey)
                case .tencent:
                    SecureField("SecretId", text: $tencentOCRSecretID)
                    SecureField("SecretKey", text: $tencentOCRSecretKey)
                case nil:
                    EmptyView()
                }

                Text("setting.advance.ocr_service.description")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }

            Section {
                Toggle(isOn: $enableYoudaoOCR) {
                    SettingRowLabel(
                        titleKey: "setting.advance.enable_youdao_ocr",
                        subtitleKey: "setting.advance.enable_youdao_ocr_desc"
                    )
                }
            }
        }
        .formStyle(.grouped)
    }

    // MARK: Private

    @Default(.baiduOCRAPIKey) private var baiduOCRAPIKey
    @Default(.baiduOCRSecretKey) private var baiduOCRSecretKey
    @Default(.tencentOCRSecretID) private var tencentOCRSecretID
    @Default(.tencentOCRSecretKey) private var tencentOCRSecretKey
    @Default(.ocrServiceID) private var ocrServiceID
    @Default(.enableYoudaoOCR) private var enableYoudaoOCR
}

// MARK: - ScreenshotTab

struct ScreenshotTab: View {
    // MARK: Internal

    var body: some View {
        Form {
            ShortcutListSection(
                "global_shortcut_setting", actions: [
                    .screenshotOCR,
                    .silentScreenshotOCR,
                    .pasteboardOCR,
                    .showOCRWindow,
                ]
            )

            Section {
                Toggle("settings.qr", isOn: $detectQR)
                Toggle("auto_query_ocr_text", isOn: $autoQueryOCRText)
                Toggle("auto_copy_ocr_text", isOn: $autoCopyOCRText)
            } header: {
                Text("setting.advance.header.ocr_settings")
            }

            Section {
                Toggle(isOn: $showOCRMenuItems) {
                    SettingRowLabel(
                        titleKey: "setting.advance.show_ocr_menu_items",
                        subtitleKey: "setting.advance.show_ocr_menu_items_desc"
                    )
                }

                Toggle(isOn: $isScreenshotTipLayerHidden) {
                    SettingRowLabel(
                        titleKey: "setting.advance.hide_screenshot_tip_layer",
                        subtitleKey: "setting.advance.hide_screenshot_tip_layer_desc"
                    )
                }
            }
        }
        .formStyle(.grouped)
    }

    // MARK: Private

    @Default(.detectQR) private var detectQR
    @Default(.autoQueryOCRText) private var autoQueryOCRText
    @Default(.autoCopyOCRText) private var autoCopyOCRText
    @Default(.showOCRMenuItems) private var showOCRMenuItems
    @Default(.isScreenshotTipLayerHidden) private var isScreenshotTipLayerHidden
}

#Preview {
    ScreenshotTab()
}
