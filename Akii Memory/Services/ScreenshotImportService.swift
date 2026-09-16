import SwiftUI
import SwiftData
import Vision

@MainActor
final class ScreenshotImportService {
    
    static func processScreenshot(_ image: UIImage, context: ModelContext) {
        // 使用中等压缩率保证识别率
        guard let imageData = image.jpegData(compressionQuality: 0.8) else { return }
        
        recognizeText(from: image) { fullText in
            saveToDatabase(text: fullText, imageData: imageData, context: context)
        }
    }
    
    private static func recognizeText(from image: UIImage, completion: @escaping (String) -> Void) {
        guard let cgImage = image.cgImage else { completion(""); return }
        
        let request = VNRecognizeTextRequest { request, _ in
            guard let results = request.results as? [VNRecognizedTextObservation] else { completion(""); return }
            let fullText = results.compactMap { $0.topCandidates(1).first?.string }.joined(separator: "\n")
            DispatchQueue.main.async { completion(fullText) }
        }
        
        request.recognitionLevel = .accurate
        request.recognitionLanguages = ["zh-Hans", "en-US"]
        
        let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
        try? handler.perform([request])
    }
    
    private static func saveToDatabase(text: String, imageData: Data, context: ModelContext) {
        let lines = text.components(separatedBy: .newlines).filter { !$0.isEmpty }
        let lowerText = text.lowercased()
        
        // 🔍 判定是否为账单：增加关键词权重
        let billKeywords = ["支付", "付款", "收款", "交易成功", "消费", "金额", "total"]
        let isBill = billKeywords.contains { lowerText.contains($0) }
        
        if isBill {
            // ✅ 识别为记账内容
            let amount = extractAmount(from: text)
            
            let expense = Expense(
                amount: amount,
                category: guessCategory(from: text),
                date: extractDate(from: text) ?? Date(),
                note: cleanTitle(lines.first ?? "账单"),
                type: (lowerText.contains("收款") || lowerText.contains("入账")) ? .income : .expense
            )
            // 💡 恢复说明：根据你的要求，这里移除了 imageData 和 content 字段，恢复到基础模型
            context.insert(expense)
            
        } else {
            // ✅ 识别为 Memo 内容
            let refinedTitle = refineMemoTitle(from: lines)
            let type = determineMemoType(text: text)
            
            let newItem = RecognizedItem(
                title: refinedTitle,
                content: text,
                date: extractDate(from: text) ?? Date(),
                type: type
            )
            context.insert(newItem)

            // 取件码/待办：在灵动岛显示 (取代原来的本地通知)
            if type == .pickupCode {
                let code = extractCode(from: text) ?? refinedTitle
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
    
    // MARK: - 🎯 算法修正区
    
    // 1. 金额提取：防止 ¥ 识别为 8 的关键逻辑
    private static func extractAmount(from text: String) -> Double {
        // 步骤：先剔除容易被 OCR 误认为 8 的货币符号
        let filteredText = text.replacingOccurrences(of: "¥", with: "")
                               .replacingOccurrences(of: "$", with: "")
                               .replacingOccurrences(of: " ", with: "")
        
        // 正则：寻找 xxx.xx 格式的数字。\\d+ 确保匹配到的是数字串
        let pattern = "(\\d+)\\.(\\d{2})"
        if let range = filteredText.range(of: pattern, options: .regularExpression) {
            return Double(filteredText[range]) ?? 0.0
        }
        
        // 备选方案：匹配纯整数
        let fallbackPattern = "\\d+"
        if let range = filteredText.range(of: fallbackPattern, options: .regularExpression) {
            return Double(filteredText[range]) ?? 0.0
        }
        
        return 0.0
    }
    
    // 2. 日期提取：优先抓取 yyyy-MM-dd
    private static func extractDate(from text: String) -> Date? {
        let pattern = "(\\d{4})[-/](\\d{1,2})[-/](\\d{1,2})"
        if let range = text.range(of: pattern, options: .regularExpression) {
            let dateStr = String(text[range]).replacingOccurrences(of: "/", with: "-")
            let df = DateFormatter()
            df.dateFormat = "yyyy-MM-dd"
            return df.date(from: dateStr)
        }
        return nil
    }

    // 3. 提取取件码（供灵动岛展示）
    private static func extractCode(from text: String) -> String? {
        let pattern = "[0-9A-Z]+(-[0-9A-Z]+)*"
        if let range = text.range(of: pattern, options: .regularExpression) {
            let value = String(text[range]).uppercased()
            return value.count >= 4 ? value : nil
        }
        return nil
    }

    private static func cleanTitle(_ raw: String) -> String {
        let forbidden = ["¥", ":", "：", "-", ">", "✅"]
        var clean = raw
        for char in forbidden { clean = clean.replacingOccurrences(of: char, with: "") }
        return clean.trimmingCharacters(in: .whitespacesAndNewlines).prefix(15).description
    }

    private static func refineMemoTitle(from lines: [String]) -> String {
        for line in lines {
            if line.contains("考试") { return "📅 考试安排" }
            if line.contains("取件") { return "📦 取件提醒" }
            if line.contains("截止") || line.contains("集合") || line.contains("报名")
                || line.contains("记得") || line.contains("需要") { return "📌 待办提醒" }
        }
        return cleanTitle(lines.first ?? "未命名记忆")
    }

    private static func guessCategory(from text: String) -> String {
        if text.contains("饭") || text.contains("食") { return "餐饮" }
        if text.contains("车") || text.contains("打车") { return "交通" }
        return "其他"
    }

    private static func determineMemoType(text: String) -> RecognizedItemType {
        if text.contains("取件") || text.contains("取餐") { return .pickupCode }
        if text.contains("考试") { return .document }
        if text.contains("截止") || text.contains("集合") || text.contains("报名")
            || text.contains("记得") || text.contains("需要") || text.contains("交")
            || text.contains("领表") || text.contains("签字") { return .todo }
        return .standard
    }
}
