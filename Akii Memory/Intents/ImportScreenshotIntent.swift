//
//  ImportScreenshotIntent.swift
//  Akii Memory
//
//  Created by DoGGle Chen on 2/12/26.
//

import AppIntents
import SwiftData
import UIKit

struct ImportScreenshotIntent: AppIntent {
    static var title: LocalizedStringResource = "导入新记忆"
    static var description = IntentDescription("批量分析截图，自动存入记账、日程或备忘录")

    @Parameter(title: "图片", supportedTypeIdentifiers: ["public.image"])
    var imageFile: IntentFile

    // ⚠️ 请务必修改为你的 Group ID
    private let appGroupID = "group.com.yourname.akiimemory"
    
    private var apiKey: String {
        let defaults = UserDefaults(suiteName: appGroupID)
        return defaults?.string(forKey: "VolcengineAPIKey")?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
    }
    
    private var modelID: String {
        let defaults = UserDefaults(suiteName: appGroupID)
        return defaults?.string(forKey: "VolcengineModel")?.trimmingCharacters(in: .whitespacesAndNewlines) ?? "doubao-seed-1-6-flash-250828"
    }

    static var parameterSummary: some ParameterSummary {
        Summary("导入截图：\(\.$imageFile)")
    }

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog & ReturnsValue<String> {
        
        if apiKey.isEmpty {
            return .result(value: "❌ 缺 Key", dialog: "请在 App 设置中配置 API Key")
        }
        
        let imageData = imageFile.data
        guard let image = UIImage(data: imageData) else {
            return .result(value: "❌ 图片无效", dialog: "无法解析图片")
        }
        
        // Setup SwiftData Context
        let schema = Schema([RecognizedItem.self, Expense.self, PartTimeJob.self])
        let config = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)
        let container = try ModelContainer(for: schema, configurations: [config])
        let context = container.mainContext
        
        do {
            // 📡 Call AI Service
            let results = try await VolcengineService.analyze(image: image, apiKey: apiKey, model: modelID)
            
            if results.isEmpty {
                return .result(value: "⚠️ 无内容", dialog: "AI 未提取到有效信息")
            }
            
            var successCount = 0
            var feedbackDetails: [String] = []
            
            for item in results {
                switch item.type {
                case "expense", "income":
                    // === 💰 Financial Logic ===
                    let isIncome = (item.type == "income")
                    let amount = item.amount ?? 0.0
                    
                    let expense = Expense(
                        amount: amount,
                        category: item.category ?? "其他",
                        date: Date(),
                        note: item.content,
                        type: isIncome ? .income : .expense,
                        merchant: item.merchantName,      // ✅ Save Merchant
                        paymentSource: item.paymentMethod, // ✅ Save Detailed Payment Method
                        imageData: imageData,             // ✅ Save Original Image for Detail View
                        content: item.content
                    )
                    context.insert(expense)
                    feedbackDetails.append("\(isIncome ? "+" : "-")¥\(amount) (\(item.merchantName ?? "账单"))")
                    
                case "pickup":
                    // === 📦 Pickup Logic ===
                    let code = item.pickupCode ?? "未知"
                    let newItem = RecognizedItem(
                        title: "📦 取件码: \(code)",
                        content: "站点: \(item.stationName ?? "")\n\(item.content)",
                        date: Date(),
                        type: .pickupCode
                    )
                    newItem.imageData = imageData
                    context.insert(newItem)
                    feedbackDetails.append("取件码: \(code)")
                    
                case "event":
                    // === 📅 Schedule Logic ===
                    let title = item.eventTitle ?? "新日程"
                    let start = item.startTime ?? ""
                    let end = item.endTime ?? ""
                    let loc = item.location ?? ""
                    
                    // ✅ Embed hidden META tags for UI parsing in MemoDetailView
                    let contentBody = """
                    时间: \(start) 至 \(end)
                    地点: \(loc)
                    详情: \(item.content)
                    """
                    
                    let newItem = RecognizedItem(
                        title: "📅 \(title)",
                        content: contentBody,
                        date: Date(),
                        type: .document
                    )
                    newItem.imageData = imageData
                    context.insert(newItem)
                    feedbackDetails.append("日程: \(title)")
                    
                default:
                    // === 📝 Standard Memo ===
                    let firstLine = item.content.components(separatedBy: .newlines).first?.prefix(10) ?? "备忘"
                    let newItem = RecognizedItem(
                        title: "📝 \(firstLine)",
                        content: item.content,
                        date: Date(),
                        type: .standard
                    )
                    newItem.imageData = imageData
                    context.insert(newItem)
                    feedbackDetails.append("备忘")
                }
                successCount += 1
            }
            
            try context.save()
            
            let summary = feedbackDetails.joined(separator: "\n")
            return .result(value: "导入 \(successCount) 条", dialog: IntentDialog(stringLiteral: "成功导入：\n\(summary)"))
            
        } catch {
            return .result(value: "❌ 错误", dialog: IntentDialog(stringLiteral: "错误: \(error.localizedDescription)"))
        }
    }
}
