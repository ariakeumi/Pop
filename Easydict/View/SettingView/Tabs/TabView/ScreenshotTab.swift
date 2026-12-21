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
                    ForEach(DetectManager.ocrServiceIDs, id: \.self) { identifier in
                        if let metadata = QueryServiceFactory.shared.metadata(withTypeId: identifier) {
                            Text(metadata.title).tag(identifier)
                        }
                    }
                }
                .onAppear {
                    if !DetectManager.ocrServiceIDs.contains(ocrServiceID) {
                        ocrServiceID = ServiceType.apple.rawValue
                    }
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

    @Default(.ocrServiceID) private var ocrServiceID
    @Default(.enableYoudaoOCR) private var enableYoudaoOCR
}

// MARK: - ScreenshotTab

struct ScreenshotTab: View {
    // MARK: Internal

    var body: some View {
        Form {
            Section {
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

    @Default(.autoQueryOCRText) private var autoQueryOCRText
    @Default(.autoCopyOCRText) private var autoCopyOCRText
    @Default(.showOCRMenuItems) private var showOCRMenuItems
    @Default(.isScreenshotTipLayerHidden) private var isScreenshotTipLayerHidden
}

#Preview {
    ScreenshotTab()
}
