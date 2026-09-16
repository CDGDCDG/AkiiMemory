////
//  GeminiService.swift
//  Akii Memory
//
//  Created by DoGGle Chen on 2/12/26.
//

import Foundation
import UIKit

// Google Gemini AI 服务
struct GeminiService {
    
    struct AnalysisResult: Codable {
        let type: String
        let content: String
        let pickupCode: String?
        let stationName: String?
        let amount: Double?
        let category: String? // ✅ 修复：改为 String?
        let eventTitle: String?
        let eventDate: String?
    }
    
    static func analyze(image: UIImage, apiKey: String, model: String = "gemini-1.5-flash") async throws -> AnalysisResult {
        // 1. 图片预处理
        guard let imageData = image.jpegData(compressionQuality: 0.6) else { throw URLError(.badURL) }
        let base64Image = imageData.base64EncodedString()
        
        // Gemini Pro Vision API URL
        guard let url = URL(string: "https://generativelanguage.googleapis.com/v1beta/models/\(model):generateContent?key=\(apiKey)") else { throw URLError(.badURL) }
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.addValue("application/json", forHTTPHeaderField: "Content-Type")
        
        // ✅ 修复：手动定义允许的分类
        let allowedCategories = "餐饮, 交通, 购物, 娱乐, 居住, 医疗, 教育, 工作, 理财, 其他"
        
        let prompt = """
        Analyze the image and return ONLY a valid JSON object.
        
        ALLOWED CATEGORIES: [\(allowedCategories)]
        
        Rules:
        1. "pickup": Logistic pickup code. Keywords: "取件码", "提货码".
        2. "income": Money IN. Keywords: "收款", "入账".
        3. "expense": Money OUT. Keywords: "支付", "付款".
        4. "event": Calendar/Schedule.
        
        JSON Structure:
        {
          "type": "pickup" | "expense" | "income" | "event" | "other",
          "content": "summary string",
          "pickupCode": "string?",
          "stationName": "string?",
          "amount": 12.34,
          "category": "string?",
          "eventTitle": "string?",
          "eventDate": "string?"
        }
        """
        
        let requestBody: [String: Any] = [
            "contents": [
                [
                    "parts": [
                        ["text": prompt],
                        ["inline_data": [
                            "mime_type": "image/jpeg",
                            "data": base64Image
                        ]]
                    ]
                ]
            ]
        ]
        
        request.httpBody = try JSONSerialization.data(withJSONObject: requestBody)
        
        let (data, response) = try await URLSession.shared.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else {
            print("Gemini Error: \(String(data: data, encoding: .utf8) ?? "Unknown")")
            throw URLError(.badServerResponse)
        }
        
        // 解析 Gemini 响应结构
        struct GeminiResponse: Decodable {
            struct Candidate: Decodable {
                struct Content: Decodable {
                    struct Part: Decodable {
                        let text: String
                    }
                    let parts: [Part]
                }
                let content: Content
            }
            let candidates: [Candidate]?
        }
        
        let geminiResp = try JSONDecoder().decode(GeminiResponse.self, from: data)
        guard let rawText = geminiResp.candidates?.first?.content.parts.first?.text else {
            throw URLError(.cannotDecodeContentData)
        }
        
        // 清洗 Markdown 标记
        let cleanJson = rawText
            .replacingOccurrences(of: "```json", with: "")
            .replacingOccurrences(of: "```", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        
        guard let jsonData = cleanJson.data(using: .utf8) else { throw URLError(.cannotDecodeContentData) }
        
        return try JSONDecoder().decode(AnalysisResult.self, from: jsonData)
    }
    
    // OpenAI 协议的简单文本连通测试占位：Gemini 使用 generateContent 端点
    static func testConnection(apiKey: String, model: String) async throws -> Bool {
        guard let url = URL(string: "https://generativelanguage.googleapis.com/v1beta/models/\(model):generateContent?key=\(apiKey)") else { return false }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.addValue("application/json", forHTTPHeaderField: "Content-Type")
        request.timeoutInterval = 20
        let body: [String: Any] = [
            "contents": [["parts": [["text": "回复 OK"]]]],
            "generationConfig": ["maxOutputTokens": 1]
        ]
        request.httpBody = try? JSONSerialization.data(withJSONObject: body)
        let (_, response) = try await URLSession.shared.data(for: request)
        return (response as? HTTPURLResponse)?.statusCode == 200
    }
}
