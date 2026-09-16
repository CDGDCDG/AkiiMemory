//
//  VolcengineService.swift
//  Akii Memory
//
//  Created by DoGGle Chen on 2/12/26.
//

import Foundation
import UIKit

/// 兼容 OpenAI 协议的视觉识别服务（豆包 Ark / DeepSeek / 自定义接口）
struct VolcengineService {

    // MARK: - 数据结构

    struct AIResponse: Codable {
        let items: [AnalysisResult]
    }

    struct AnalysisResult: Codable {
        let type: String       // "event", "expense", "income", "pickup", "other"
        let content: String    // 详情描述

        // ✅ 财务增强字段
        let merchantName: String?    // 交易对象：如“星巴克”、“Apple”、“国家电网”
        let paymentMethod: String?   // 支付方式：如“工商银行储蓄卡(0000)”、“微信余额”、“余额宝”

        // 日程字段
        let eventTitle: String?
        let startTime: String? // 格式: YYYY-MM-dd HH:mm
        let endTime: String?   // 格式: YYYY-MM-dd HH:mm
        let location: String?

        // 账单/其他通用字段
        let amount: Double?
        let category: String?
        let pickupCode: String?
        let stationName: String?
    }

    enum VolcError: Error, LocalizedError {
        case apiError(String)
        case invalidResponse
        case imageProcessingFailed

        var errorDescription: String? {
            switch self {
            case .apiError(let msg): return "API 报错: \(msg)"
            case .invalidResponse: return "无法解析服务器响应"
            case .imageProcessingFailed: return "图片处理失败"
            }
        }
    }

    // MARK: - 工具

    /// 统一拼接接口地址：去掉末尾多余的 "/" 以防重复
    private static func endpoint(baseURL: String, path: String) -> URL? {
        var base = baseURL.trimmingCharacters(in: .whitespacesAndNewlines)
        while base.hasSuffix("/") { base.removeLast() }
        return URL(string: base + path)
    }

    // MARK: - 获取可用模型列表 (OpenAI 兼容 /models)

    static func fetchModels(baseURL: String, apiKey: String) async throws -> [String] {
        guard let url = endpoint(baseURL: baseURL, path: "/models") else {
            throw URLError(.badURL)
        }

        var request = URLRequest(url: url)
        request.timeoutInterval = 30
        if !apiKey.isEmpty {
            request.addValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        }

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw VolcError.invalidResponse
        }

        guard (200...299).contains(httpResponse.statusCode) else {
            throw VolcError.apiError("状态码 \(httpResponse.statusCode)")
        }

        struct ModelsResponse: Decodable {
            struct ModelItem: Decodable {
                let id: String
            }
            let data: [ModelItem]
        }

        guard let parsed = try? JSONDecoder().decode(ModelsResponse.self, from: data) else {
            throw VolcError.invalidResponse
        }

        // 过滤掉 embedding / rerank 等不适合对话生成的模型，保留 vision 相关
        let excluded = ["embedding", "rerank", "tts", "asr", "ocr-s"]
        return parsed.data
            .map { $0.id }
            .filter { id in
                let lower = id.lowercased()
                return !excluded.contains { lower.contains($0) }
            }
            .sorted()
    }

    // MARK: - 核心分析方法

    static func analyze(image: UIImage, baseURL: String, apiKey: String, model: String) async throws -> [AnalysisResult] {
        // 1. 图片处理
        let resizedImage = resizeImage(image, targetSize: CGSize(width: 1024, height: 1024))
        guard let imageData = resizedImage.jpegData(compressionQuality: 0.6) else {
            throw VolcError.imageProcessingFailed
        }
        let base64Image = imageData.base64EncodedString()
        let dataUrl = "data:image/jpeg;base64,\(base64Image)"

        // 2. 构建 URL
        guard let url = endpoint(baseURL: baseURL, path: "/chat/completions") else {
            throw URLError(.badURL)
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.addValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.addValue("application/json", forHTTPHeaderField: "Content-Type")
        request.timeoutInterval = 60

        // 3. Prompt (强制多条目 + 财务细节提取 + 强制时间格式)
        let allowedCategories = "餐饮, 交通, 购物, 娱乐, 居住, 医疗, 教育, 工作, 理财, 其他"

        let systemPrompt = """
        Analyze the image and return a JSON object with a key "items" containing an array.
        ALLOWED CATEGORIES: [\(allowedCategories)]

        🔴 CRITICAL RULES:
        1. **Multi-item**: Extract ALL visible items (e.g. 4 exams in a list -> 4 items).

        2. **Financial Items (expense/income)**:
           - **merchantName**: Extract the specific counterparty (e.g., "Starbucks", "Apple", "McDonald's", "State Grid").
           - **paymentMethod**: Extract specific payment source found in the text.
             - ❌ DO NOT use "Electronic Payment" or generic terms.
             - ✅ USE specific info like "ICBC Debit Card (1234)", "WeChat Balance", "Alipay Balance", "Huabei", "Yu'ebao".
           - **amount**: Number only.

        3. **Events**:
           - ONLY for Schedules, Exams, Meetings. NOT for transaction dates on receipts.
           - MUST extract "startTime" and "endTime" in "YYYY-MM-dd HH:mm" format.
           - If year missing, use 2025. If end time missing, add 1 hour to startTime.

        4. **Pickup**: Logistic codes and station names.

        JSON Structure:
        {
          "items": [
            {
              "type": "event" | "expense" | "income" | "pickup" | "other",
              "content": "string",
              "merchantName": "string",
              "paymentMethod": "string",
              "eventTitle": "string",
              "startTime": "2025-06-24 09:00",
              "endTime": "2025-06-24 11:00",
              "location": "string",
              "amount": 12.34,
              "category": "string",
              "pickupCode": "string",
              "stationName": "string"
            }
          ]
        }
        """

        let requestBody: [String: Any] = [
            "model": model,
            "messages": [
                ["role": "system", "content": systemPrompt],
                [
                    "role": "user",
                    "content": [
                        ["type": "text", "text": "Extract all items with maximum financial and schedule detail."],
                        ["type": "image_url", "image_url": ["url": dataUrl]]
                    ]
                ]
            ],
            "temperature": 0.1
        ]

        request.httpBody = try JSONSerialization.data(withJSONObject: requestBody)

        // 4. 发送请求
        let config = URLSessionConfiguration.ephemeral
        let session = URLSession(configuration: config)
        let (data, response) = try await session.data(for: request)

        // 5. 错误处理
        if let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode != 200 {
            let errorBody = String(data: data, encoding: .utf8) ?? "未知错误"
            struct VolcErrorResponse: Decodable {
                struct ErrorDetail: Decodable { let message: String }
                let error: ErrorDetail?
            }
            if let parsed = try? JSONDecoder().decode(VolcErrorResponse.self, from: data), let msg = parsed.error?.message {
                throw VolcError.apiError(msg)
            }
            throw VolcError.apiError("状态码 \(httpResponse.statusCode): \(errorBody)")
        }

        // 6. 解析结果
        struct VolcResponse: Decodable {
            struct Choice: Decodable { struct Message: Decodable { let content: String } ; let message: Message }
            let choices: [Choice]
        }

        let volcResp = try JSONDecoder().decode(VolcResponse.self, from: data)
        guard let rawContent = volcResp.choices.first?.message.content else {
            throw VolcError.invalidResponse
        }

        let cleanJson = rawContent
            .replacingOccurrences(of: "```json", with: "")
            .replacingOccurrences(of: "```", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)

        guard let jsonData = cleanJson.data(using: .utf8) else {
            throw VolcError.invalidResponse
        }

        let resultWrapper = try JSONDecoder().decode(AIResponse.self, from: jsonData)
        return resultWrapper.items
    }

    // 连接测试
    static func testConnection(baseURL: String, apiKey: String, model: String) async throws -> Bool {
        guard let url = endpoint(baseURL: baseURL, path: "/chat/completions") else { return false }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.addValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.addValue("application/json", forHTTPHeaderField: "Content-Type")
        request.timeoutInterval = 20
        let body: [String: Any] = ["model": model, "messages": [["role": "user", "content": "Hi"]], "max_tokens": 1]
        request.httpBody = try? JSONSerialization.data(withJSONObject: body)
        let (_, response) = try await URLSession.shared.data(for: request)
        return (response as? HTTPURLResponse)?.statusCode == 200
    }

    private static func resizeImage(_ image: UIImage, targetSize: CGSize) -> UIImage {
        let size = image.size
        let widthRatio  = targetSize.width  / size.width
        let heightRatio = targetSize.height / size.height
        var newSize: CGSize
        if(widthRatio > heightRatio) {
            newSize = CGSize(width: size.width * heightRatio, height: size.height * heightRatio)
        } else {
            newSize = CGSize(width: size.width * widthRatio,  height: size.height * widthRatio)
        }
        let rect = CGRect(x: 0, y: 0, width: newSize.width, height: newSize.height)
        UIGraphicsBeginImageContextWithOptions(newSize, false, 1.0)
        image.draw(in: rect)
        let newImage = UIGraphicsGetImageFromCurrentImageContext()
        UIGraphicsEndImageContext()
        return newImage ?? image
    }
}