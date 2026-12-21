//
//  CloudOCRServiceTests.swift
//  EasydictTests
//
//  Copyright © 2026 izual. All rights reserved.
//

import AppKit
@testable import Easydict
import Testing

@Suite(.tags(.requiresLocalEnvironment))
struct CloudOCRServiceTests {
    @Test(arguments: CloudOCRProvider.allCases)
    func recognizesImage(provider: CloudOCRProvider) async throws {
        let env = ProcessInfo.processInfo.environment
        let prefix = provider == .baidu ? "BAIDU_OCR_" : "TENCENT_OCR_"
        let configured = provider.credentials
        let id = env[prefix + "ID"] ?? configured.id
        let secret = env[prefix + "SECRET"] ?? configured.secret
        guard !id.isEmpty, !secret.isEmpty else {
            try Test.cancel("Configure OCR credentials for \(provider.rawValue)")
        }
        let service = CloudOCRService(provider, credentials: (id, secret))
        let image = try NSImage.loadTestImage(named: "ocr-en-formula.png")
        let result = try await service.ocr(image, from: .english, to: .simplifiedChinese)
        let recognized = try #require(result)
        #expect(recognized.mergedText.contains("EDLUNA-4736"))
        #expect(recognized.ocrTextArray.map(\.text) == recognized.texts)
    }
}
