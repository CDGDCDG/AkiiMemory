//
//  OCRService.swift
//  Akii Memory
//
//  Created by DoGGle Chen on 2/11/26.
//


import Vision
import UIKit

// MARK: - OCRService
enum OCRService {

    /// 核心入口：传入图片，返回识别后的纯文本
    /// - Parameter image: 需要识别的 UIImage (截图或照片)
    /// - Returns: 识别到的所有文本，按阅读顺序拼接，以换行符分隔
    static func recognize(from image: UIImage) async throws -> String {
        
        // 1. 转换图片格式 (Vision 需要 CGImage)
        guard let cgImage = image.cgImage else {
            throw OCRError.invalidImage
        }

        // 2. 创建识别请求
        let request = VNRecognizeTextRequest()
        
        // ⚠️ 关键优化：指定识别语言
        // 优先中文(zh-Hans)，其次英文(en-US)
        // 这对于识别 "取件码 8839" 或 "Starbucks" 至关重要
        request.recognitionLanguages = ["zh-Hans", "en-US"]
        
        // 精度模式：.accurate (慢一点点，但对小票/快递单这种模糊文本极其重要)
        // .fast 模式虽然快，但在识别数字时很容易出错（把 0 认成 O）
        request.recognitionLevel = .accurate
        
        // 开启语言矫正 (利用上下文修正错别字)
        request.usesLanguageCorrection = true

        // 3. 执行识别 (在后台线程)
        return try await withCheckedThrowingContinuation { continuation in
            let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
            
            do {
                try handler.perform([request])
                
                // 4. 处理结果
                guard let observations = request.results else {
                    continuation.resume(returning: "")
                    return
                }
                
                // 提取文本
                // 过滤掉置信度低于 0.3 的噪点 (避免识别出奇怪的符号)
                let recognizedText = observations
                    .compactMap { observation in
                        observation.topCandidates(1).first
                    }
                    .filter { $0.confidence > 0.3 }
                    .map { $0.string }
                    .joined(separator: "\n")
                
                continuation.resume(returning: recognizedText)
                
            } catch {
                continuation.resume(throwing: error)
            }
        }
    }
}

// MARK: - Error Handling
enum OCRError: Error, LocalizedError {
    case invalidImage
    
    var errorDescription: String? {
        switch self {
        case .invalidImage:
            return "无法解析图片数据，请重试。"
        }
    }
}
