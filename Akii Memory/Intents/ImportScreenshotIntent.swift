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

    // ⚠️ 统一使用 App Constants 中的 Group ID
    private let appGroupID = AppConstants.appGroupID

    // ✅ 当前激活的 AI 配置（多档案），直接读 UserDefaults（非隔离）
    private static var activeConfig: AIAgentProfile? {
        AIAgentStore.activeProfileFromDefaults()
    }

    static var parameterSummary: some ParameterSummary {
        Summary("导入截图：\(\.$imageFile)")
    }

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog & ReturnsValue<String> {
        
        guard let config = Self.activeConfig, !config.apiKey.isEmpty else {
            return .result(value: "❌ 缺 Key", dialog: "请在 App 设置中配置「AI Agent」并设为默认")
        }
        
        let imageData = imageFile.data
        guard let image = UIImage(data: imageData) else {
            return .result(value: "❌ 图片无效", dialog: "无法解析图片")
        }
        
        //Setup SwiftData Context —— 复用 App 全局共享的容器，
        // 避免新建 ModelContainer 与已在运行的主 App 争用同一 store，导致 swiftdata.swiftdata error.
        let context = sharedModelContainer.mainContext
        
        do {
            // 📡 Call AI Service —— 根据档案的供应商类型分派
            let results: [VolcengineService.AnalysisResult] = try await Self.analyze(
                image: image,
                config: config
            )
            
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

    // MARK: - 按供应商类型分派

    /// 根据配置档案的供应商类型调用对应的分析服务，统一返回 OpenAI 兼容协议的结果结构。
    private static func analyze(image: UIImage, config: AIAgentProfile) async throws -> [VolcengineService.AnalysisResult] {
        switch config.provider {
        case .custom:
            return try await VolcengineService.analyze(
                image: image,
                baseURL: AIAgentStore.normalizeBaseURL(config.baseURL),
                apiKey: config.apiKey,
                model: config.model
            )
        case .gemini:
            let result = try await GeminiService.analyze(image: image, apiKey: config.apiKey, model: config.model)
            // Gemini 返回单条结果：映射为统一结构（事件时间用 eventDate），供下方 switch 复用
            return [VolcengineService.AnalysisResult(
                type: result.type,
                content: result.content,
                merchantName: nil,
                paymentMethod: nil,
                eventTitle: result.eventTitle,
                startTime: result.eventDate,
                endTime: nil,
                location: nil,
                amount: result.amount,
                category: result.category,
                pickupCode: result.pickupCode,
                stationName: result.stationName
            )]
        }
    }
}
