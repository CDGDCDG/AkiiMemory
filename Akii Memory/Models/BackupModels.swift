//
//  BackupModels.swift
//  Akii Memory
//
//  Created by DoGGle Chen on 2/12/26.
//

import Foundation
import SwiftData

// 用于 JSON 导出/导入的中间结构体 (DTO)

struct BackupRoot: Codable {
    let version: Int
    let date: Date
    let items: [BackupRecognizedItem]
    let expenses: [BackupExpense]
    let partTimeJobs: [BackupPartTimeJob]
    // ✅ 已移除 diaryEvents
}

struct BackupRecognizedItem: Codable {
    let id: UUID
    let title: String
    let content: String
    let date: Date
    let typeRawValue: String
    let imageData: Data?
    let note: String
    // ✅ 已移除 isCompleted
}

struct BackupExpense: Codable {
    let id: UUID?
    let amount: Double
    let category: String
    let date: Date
    let note: String
    let typeRawValue: String
    let imageData: Data?
    let content: String // ✅ 新增支持 content 字段
}

struct BackupPartTimeJob: Codable {
    let date: Date
    let content: String
    let duration: Double
    let payer: String
    let note: String
    let typeRawValue: String
    let customIncome: Double?
    let isPaid: Bool
    let expenseID: UUID?
    let id: UUID?
}
