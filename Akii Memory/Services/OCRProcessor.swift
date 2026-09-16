//
//  OCRProcessor.swift
//  Akii Memory
//
//  Created by DoGGle Chen on 2/12/26.
//

import SwiftUI
import Vision
import SwiftData

@MainActor
class OCRProcessor {
    
    // MARK: - 处理并保存 (针对 ScannerView 使用)
    static func processAndSave(image: UIImage, context: ModelContext) {
        guard let cgImage = image.cgImage else { return }
        
        // 1. 创建请求
        let request = VNRecognizeTextRequest { request, error in
            guard let observations = request.results as? [VNRecognizedTextObservation] else { return }
            
            // 提取文本
            let recognizedStrings = observations.compactMap { $0.topCandidates(1).first?.string }
            let fullText = recognizedStrings.joined(separator: "\n")
            
            // 回到主线程保存
            DispatchQueue.main.async {
                saveToDatabase(text: fullText, image: image, context: context)
            }
        }
        
        // ✅ 修复：显式指定识别级别，解决 "Cannot infer contextual base"
        request.recognitionLevel = VNRequestTextRecognitionLevel.accurate
        request.usesLanguageCorrection = true
        request.recognitionLanguages = ["zh-Hans", "en-US"]
        
        // 2. 执行请求
        let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
        DispatchQueue.global(qos: .userInitiated).async {
            try? handler.perform([request])
        }
    }
    
    // MARK: - 私有保存逻辑
    private static func saveToDatabase(text: String, image: UIImage, context: ModelContext) {
        guard let imageData = image.jpegData(compressionQuality: 0.7) else { return }
        
        let lines = text.components(separatedBy: .newlines).filter { !$0.isEmpty }
        let title = lines.first ?? "扫描文档"
        let shortTitle = title.count > 20 ? String(title.prefix(20)) : title
        let lowerText = text.lowercased()
        
        if lowerText.contains("支付") || lowerText.contains("收款") || lowerText.contains("消费")
            || lowerText.contains("账单") || lowerText.contains("金额") || lowerText.contains("total") {
            // 1. 记账
            let amount = extractAmount(from: text)
            
            // ✅ 修复：严格遵守 Expense.swift 的 init 顺序
            // amount -> category -> date -> note -> type -> imageData -> content
            let expense = Expense(
                amount: amount,
                category: "扫描导入",
                date: Date(),        // date 在 note 之前
                note: shortTitle,    // note 在 date 之后
                type: lowerText.contains("收款") ? .income : .expense,
                imageData: imageData,
                content: text
            )
            context.insert(expense)
            
        } else {
            // 2. Memo
            let type = determineType(text: text)
            
            // ✅ 修复：Memo 初始化
            let memo = RecognizedItem(
                title: shortTitle,
                content: text,
                date: Date(),
                type: type,
                imageData: imageData,
                note: ""
            )
            context.insert(memo)
            
            // 取件码/待办：在灵动岛显示 (取代原来的本地通知)
            if type == .pickupCode {
                let code = extractCode(from: text) ?? extractCode(from: shortTitle) ?? shortTitle
                if LiveActivityManager.isFoodPickupText(text) {
                    // 餐饮取餐码：常驻显示，用户点「已完成」后关闭
                    LiveActivityManager.shared.showFoodPickup(code: code)
                } else {
                    // 快递取件码：显示 30 秒后自动消失
                    LiveActivityManager.shared.showPickup(code: code)
                }
            } else if type == .todo {
                LiveActivityManager.shared.showTodo(text: text)
            }
        }
        
        try? context.save()
    }
    
    // 辅助：提取金额
    private static func extractAmount(from text: String) -> Double {
        let pattern = "\\d+(\\.\\d{1,2})?"
        if let range = text.range(of: pattern, options: .regularExpression) {
            return Double(String(text[range])) ?? 0.0
        }
        return 0.0
    }

    // 辅助：提取取件码（形如 8-3902 / 123456）
    private static func extractCode(from text: String) -> String? {
        let pattern = "[0-9A-Z]+(-[0-9A-Z]+)*"
        if let range = text.range(of: pattern, options: .regularExpression) {
            let value = String(text[range]).uppercased()
            return value.count >= 4 ? value : nil
        }
        return nil
    }
    
    // 辅助：判断类型
    private static func determineType(text: String) -> RecognizedItemType {
        if text.contains("取件") || text.contains("提货") || text.contains("取餐") {
            return .pickupCode
        } else if text.contains("会议") || text.contains("日程") || text.contains("考试") {
            return .document
        } else if text.contains("截止") || text.contains("集合") || text.contains("报名")
                    || text.contains("记得") || text.contains("需要") || text.contains("交")
                    || text.contains("领表") || text.contains("签字") {
            return .todo // ✅ 待办事项
        } else {
            return .standard // ✅ 修复：使用 .standard 替代 .general
        }
    }
}
