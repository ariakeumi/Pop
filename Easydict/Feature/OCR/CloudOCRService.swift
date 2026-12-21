//
//  CloudOCRService.swift
//  Easydict
//
//  Copyright © 2026 izual. All rights reserved.
//

import Alamofire
import AppKit
import CryptoKit
import Defaults

// MARK: - CloudOCRProvider

enum CloudOCRProvider: String, CaseIterable {
    case baidu = "BaiduCloudOCR"
    case tencent = "TencentCloudOCR"

    // MARK: Internal

    var title: String {
        switch self {
        case .baidu: String(localized: "ocr.baidu_cloud")
        case .tencent: String(localized: "ocr.tencent_cloud")
        }
    }

    var credentials: (id: String, secret: String) {
        switch self {
        case .baidu: (Defaults[.baiduOCRAPIKey], Defaults[.baiduOCRSecretKey])
        case .tencent: (Defaults[.tencentOCRSecretID], Defaults[.tencentOCRSecretKey])
        }
    }
}

// MARK: - CloudOCRService

/// OCR-only providers are independent of the translation service list.
final class CloudOCRService: QueryService {
    // MARK: Lifecycle

    required convenience init() {
        self.init(.baidu)
    }

    init(_ provider: CloudOCRProvider, credentials: (id: String, secret: String)? = nil) {
        self.credentials = credentials ?? provider.credentials
        self.provider = provider
        super.init()
    }

    // MARK: Internal

    override func serviceType() -> ServiceType { ServiceType(rawValue: provider.rawValue) }
    override func name() -> String { provider.title }
    override func supportsOCR() -> Bool { true }

    override func ocr(_ image: NSImage, from: Language, to: Language) async throws -> OCRResult? {
        let id = credentials.id.trimmingCharacters(in: .whitespacesAndNewlines)
        let secret = credentials.secret.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !id.isEmpty, !secret.isEmpty else { throw QueryError(type: .missingSecretKey) }
        guard let data = image.pngData() else { throw QueryError(type: .parameter) }

        let lines: [String]
        switch provider {
        case .baidu:
            lines = try await baiduOCR(data, id: id, secret: secret)
        case .tencent:
            lines = try await tencentOCR(data, id: id, secret: secret)
        }
        let result = OCRResult()
        result.texts = lines.filter { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
        guard !result.texts.isEmpty else { throw QueryError(type: .noResult) }
        result.ocrTextArray = result.texts.map { line in
            let text = OCRText()
            text.text = line
            return text
        }
        result.mergedText = result.texts.joined(separator: "\n")
        return result
    }

    // MARK: Private

    private struct BaiduResponse: Decodable {
        struct Word: Decodable {
            let words: String
        }

        let accessToken: String?
        let errorDescription: String?
        let errorMsg: String?
        let wordsResult: [Word]?
    }

    private struct TencentEnvelope: Decodable {
        struct Response: Decodable {
            struct Failure: Decodable {
                enum CodingKeys: String, CodingKey { case message = "Message" }

                let message: String
            }

            struct Line: Decodable {
                enum CodingKeys: String, CodingKey { case text = "DetectedText" }

                let text: String
            }

            enum CodingKeys: String, CodingKey {
                case error = "Error"
                case lines = "TextDetections"
            }

            let error: Failure?
            let lines: [Line]?
        }

        enum CodingKeys: String, CodingKey { case response = "Response" }

        let response: Response
    }

    private let credentials: (id: String, secret: String)
    private let provider: CloudOCRProvider

    private func baiduOCR(_ data: Data, id: String, secret: String) async throws -> [String] {
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        let auth = try await AF.request(
            "https://aip.baidubce.com/oauth/2.0/token", method: .post,
            parameters: ["grant_type": "client_credentials", "client_id": id, "client_secret": secret]
        ).serializingDecodable(BaiduResponse.self, decoder: decoder).value
        guard let token = auth.accessToken, !token.isEmpty else {
            throw QueryError(type: .api, message: auth.errorDescription)
        }
        try Task.checkCancellation()
        let endpoint = try URLEncoding.queryString.encode(
            URLRequest(url: "https://aip.baidubce.com/rest/2.0/ocr/v1/general_basic", method: .post),
            with: ["access_token": token]
        )
        var request = try URLEncoding.httpBody.encode(endpoint, with: ["image": data.base64EncodedString()])
        request.cachePolicy = .reloadIgnoringLocalCacheData
        let result = try await AF.request(request).serializingDecodable(BaiduResponse.self, decoder: decoder).value
        guard let words = result.wordsResult else { throw QueryError(type: .api, message: result.errorMsg) }
        return words.map(\.words)
    }

    private func tencentOCR(_ data: Data, id: String, secret: String) async throws -> [String] {
        let body = try JSONEncoder().encode(["ImageBase64": data.base64EncodedString()])
        let host = "ocr.tencentcloudapi.com"
        let contentType = "application/json; charset=utf-8"
        let now = Date()
        let timestamp = Int(now.timeIntervalSince1970)
        let day = now.ISO8601Format(.iso8601.year().month().day())
        let scope = "\(day)/ocr/tc3_request"
        let headers = "content-type:\(contentType)\nhost:\(host)\n"
        let signed = "content-type;host"
        let canonical = "POST\n/\n\n\(headers)\n\(signed)\n\(digest(body))"
        let message = "TC3-HMAC-SHA256\n\(timestamp)\n\(scope)\n\(digest(Data(canonical.utf8)))"

        // TC3 derives a UTC day and service specific signing key.
        var key = SymmetricKey(data: Data("TC3\(secret)".utf8))
        for part in [day, "ocr", "tc3_request"] {
            key = SymmetricKey(data: Data(HMAC<SHA256>.authenticationCode(for: Data(part.utf8), using: key)))
        }
        let signature = HMAC<SHA256>.authenticationCode(for: Data(message.utf8), using: key)
            .map { String(format: "%02x", $0) }.joined()
        let authorization = "TC3-HMAC-SHA256 Credential=\(id)/\(scope), SignedHeaders=\(signed), Signature=\(signature)"
        var request = try URLRequest(url: "https://\(host)/", method: .post, headers: [
            "Content-Type": contentType, "Authorization": authorization,
            "X-TC-Action": "GeneralBasicOCR", "X-TC-Version": "2018-11-19",
            "X-TC-Timestamp": String(timestamp),
        ])
        request.httpBody = body
        let envelope = try await AF.request(request).serializingDecodable(TencentEnvelope.self).value
        let response = envelope.response
        guard let lines = response.lines else { throw QueryError(type: .api, message: response.error?.message) }
        return lines.map(\.text)
    }

    private func digest(_ data: Data) -> String {
        SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
    }
}
