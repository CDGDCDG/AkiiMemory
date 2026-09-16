//
//  JobSyncService.swift
//  Akii Memory
//
//  Created by DoGGle Chen on 9/16/26.
//

import Foundation
import SwiftData

/// 负责「工作板进账 <-> 记账板收入」的同步逻辑。
///
/// 规则：
/// - 工作标记为「已结款」且金额 > 0 时，自动在记账板块创建一条「收入」记录；
/// - 工作被取消结款时，删除对应的收入记录；
/// - 已关联的收入记录会被实时更新（金额、日期、备注）。
@MainActor
enum JobSyncService {

    /// 同步单条工作的收入到记账板块（幂等）
    static func syncExpense(for job: PartTimeJob, context: ModelContext) {
        let income = job.income

        if job.isPaid && income > 0 {
            if let expenseID = job.expenseID {
                // 已有关联记录 → 更新内容
                if let expense = findExpense(id: expenseID, context: context) {
                    update(expense: expense, from: job)
                } else {
                    // 关联记录不存在（可能被手动删除）→ 重新创建并重连
                    let expense = createExpense(from: job)
                    context.insert(expense)
                    job.expenseID = expense.id
                }
            } else {
                // 首次结款 → 新建收入记录
                let expense = createExpense(from: job)
                context.insert(expense)
                job.expenseID = expense.id
            }
        } else if !job.isPaid {
            // 取消结款 → 删除对应收入
            if let expenseID = job.expenseID, let expense = findExpense(id: expenseID, context: context) {
                context.delete(expense)
            }
            job.expenseID = nil
        }

        try? context.save()
    }

    /// 对「老数据」做补偿同步：已结款但没有关联记录的，尝试自动补建收入。
    /// 在导入 CSV / 恢复备份后调用。
    static func reconcileAll(context: ModelContext) {
        guard let jobs = try? context.fetch(FetchDescriptor<PartTimeJob>()) else { return }
        for job in jobs where job.isPaid {
            syncExpense(for: job, context: context)
        }
        // reconcileAll 内多次 save，这里做最后一次落盘
        try? context.save()
    }

    // MARK: - 私有工具

    private static func findExpense(id: UUID, context: ModelContext) -> Expense? {
        let predicate = #Predicate<Expense> { $0.id == id }
        let descriptor = FetchDescriptor<Expense>(predicate: predicate)
        return (try? context.fetch(descriptor))?.first
    }

    private static func createExpense(from job: PartTimeJob) -> Expense {
        Expense(
            amount: job.income,
            category: "工作收入",
            date: job.date,
            note: job.content.isEmpty ? (job.payer.isEmpty ? "兼职收入" : job.payer) : job.content,
            type: .income,
            merchant: job.payer.isEmpty ? nil : job.payer,
            content: "来自工作记录：\(job.content)"
        )
    }

    private static func update(expense: Expense, from job: PartTimeJob) {
        expense.amount = job.income
        expense.category = "工作收入"
        expense.date = job.date
        expense.note = job.content.isEmpty ? (job.payer.isEmpty ? "兼职收入" : job.payer) : job.content
        expense.type = .income
        expense.merchant = job.payer.isEmpty ? nil : job.payer
        expense.content = "来自工作记录：\(job.content)"
    }
}