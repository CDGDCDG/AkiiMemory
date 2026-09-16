//
//  JobType.swift
//  Akii Memory
//
//  Created by DoGGle Chen on 2/11/26.
//


import Foundation
import SwiftData

// ✅ 1. 重命名为 PartTimeJobType，以匹配 BackupManager 和其他文件中的引用
enum PartTimeJobType: String, Codable, CaseIterable, Identifiable {
    case workStudy = "勤工俭学"
    case other = "其他兼职"
    
    var id: String { self.rawValue }
}

@Model
final class PartTimeJob {
    // MARK: - 属性定义
    @Attribute var id: UUID
    var date: Date
    var content: String
    var duration: Double      // 工时（小时）
    var payer: String         // 挂账对象/单位
    var note: String          // 备注
    var type: PartTimeJobType // ✅ 使用新的枚举类型
    var customIncome: Double? // 用于"其他兼职"的手动输入金额
    var isPaid: Bool          // 结款状态
    
    /// 关联的记账（收入）记录 id，用于工作进账 <-> 记账收入的双向同步
    var expenseID: UUID?
    
    // MARK: - 初始化构造器
    // 💡 提示：参数顺序必须与 BackupManager 和 OCRProcessor 中的调用完全一致
    // 顺序：date -> content -> duration -> payer -> note -> type -> customIncome -> isPaid
    init(
        id: UUID = UUID(),
        date: Date = .now,
        content: String = "",
        duration: Double = 0,
        payer: String = "",
        note: String = "",
        type: PartTimeJobType = .workStudy, // ✅ 默认值类型更新
        customIncome: Double? = nil,
        isPaid: Bool = false,
        expenseID: UUID? = nil
    ) {
        self.id = id
        self.date = date
        self.content = content
        self.duration = duration
        self.payer = payer
        self.note = note
        self.type = type
        self.customIncome = customIncome
        self.isPaid = isPaid
        self.expenseID = expenseID
    }
    
    // MARK: - 计算属性
    /// 根据类型自动计算本单收入
    var income: Double {
        if type == .workStudy {
            // 勤工俭学按 24元/小时 计算
            return duration * 25.0
        } else {
            // 其他兼职使用自定义金额
            return customIncome ?? 0.0
        }
    }
}
