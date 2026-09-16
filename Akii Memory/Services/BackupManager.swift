//
//  BackupManager.swift
//  Akii Memory
//
//  Created by DoGGle Chen on 2/12/26.
//

import SwiftUI
import SwiftData
import UniformTypeIdentifiers

@MainActor
class BackupManager {
    
    // MARK: - 导出 (Backup)
    static func createBackupFile(context: ModelContext) -> URL? {
        do {
            // 1. 获取所有数据
            let expensesDescriptor = FetchDescriptor<Expense>()
            let expenses = try context.fetch(expensesDescriptor)
            
            let jobsDescriptor = FetchDescriptor<PartTimeJob>()
            let jobs = try context.fetch(jobsDescriptor)
            
            let memosDescriptor = FetchDescriptor<RecognizedItem>()
            let memos = try context.fetch(memosDescriptor)
            
            // 2. 转换为 DTO (Data Transfer Object)
            // BackupRoot 和对应的 DTO 结构体必须在 BackupModels.swift 中定义
            let backupData = BackupRoot(
                version: 1, // 版本号，方便未来迁移
                date: Date(),
                items: memos.map { item in
                    BackupRecognizedItem(
                        id: item.id,
                        title: item.title,
                        content: item.content,
                        date: item.date,
                        typeRawValue: item.type.rawValue,
                        imageData: item.imageData,
                        note: item.note
                        // ❌ 已移除 isCompleted
                    )
                },
                expenses: expenses.map { expense in
                    BackupExpense(
                        id: expense.id,
                        amount: expense.amount,
                        category: expense.category,
                        date: expense.date,
                        note: expense.note,
                        typeRawValue: expense.type.rawValue,
                        imageData: expense.imageData,
                        content: expense.content // ✅ 新增 content 支持
                    )
                },
                partTimeJobs: jobs.map { job in
                    BackupPartTimeJob(
                        date: job.date,
                        content: job.content,
                        duration: job.duration,
                        payer: job.payer,
                        note: job.note,
                        typeRawValue: job.type.rawValue,
                        customIncome: job.customIncome,
                        isPaid: job.isPaid,
                        expenseID: job.expenseID,
                        id: job.id
                    )
                }
            )
            
            // 3. 编码为 JSON
            let encoder = JSONEncoder()
            encoder.outputFormatting = .prettyPrinted
            encoder.dateEncodingStrategy = .iso8601
            let data = try encoder.encode(backupData)
            
            // 4. 写入临时文件
            let tempDir = FileManager.default.temporaryDirectory
            let fileName = "AkiiBackup_\(Int(Date().timeIntervalSince1970)).json"
            let fileURL = tempDir.appendingPathComponent(fileName)
            try data.write(to: fileURL)
            
            return fileURL
            
        } catch {
            print("备份失败: \(error)")
            return nil
        }
    }
    
    // MARK: - 导入 (Restore)
    static func restoreBackup(from url: URL, context: ModelContext) throws {
        // 1. 读取并解码
        let data = try Data(contentsOf: url)
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        
        // 解码为 BackupRoot (DTO)
        let backupContainer = try decoder.decode(BackupRoot.self, from: data)
        
        // 2. 恢复记账 (Expense)
        for dto in backupContainer.expenses {
            // 参数顺序: id -> amount -> category -> date -> note -> type -> imageData -> content
            let item = Expense(
                id: dto.id ?? UUID(),
                amount: dto.amount,
                category: dto.category,
                date: dto.date,
                note: dto.note,
                type: ExpenseType(rawValue: dto.typeRawValue) ?? .expense,
                imageData: dto.imageData,
                content: dto.content
            )
            context.insert(item)
        }
        
        // 3. 恢复兼职 (PartTimeJob)
        for dto in backupContainer.partTimeJobs {
            // 参数顺序: id -> date -> content -> duration -> payer -> note -> type -> customIncome -> isPaid -> expenseID
            let item = PartTimeJob(
                id: dto.id ?? UUID(),
                date: dto.date,
                content: dto.content,
                duration: dto.duration,
                payer: dto.payer,
                note: dto.note,
                type: PartTimeJobType(rawValue: dto.typeRawValue) ?? .workStudy,
                customIncome: dto.customIncome,
                isPaid: dto.isPaid,
                expenseID: dto.expenseID
            )
            context.insert(item)
        }
        
        // 4. 恢复 Memo (RecognizedItem)
        for dto in backupContainer.items {
            // 旧数据兼容：如果备份里有 old type，映射到 .standard
            var type: RecognizedItemType
            if let newType = RecognizedItemType(rawValue: dto.typeRawValue) {
                type = newType
            } else {
                type = .standard // 默认回退到标准类型
            }
            
            // 参数顺序: title -> content -> date -> type -> imageData -> note
            let item = RecognizedItem(
                title: dto.title,
                content: dto.content,
                date: dto.date,
                type: type,
                imageData: dto.imageData,
                note: dto.note
            )
            // ❌ 已移除 item.isCompleted = dto.isCompleted
            context.insert(item)
        }
        
        // 5. 提交事务
        try context.save()

        // 6. 补偿同步：旧备份/未链接的已结款工作，补建对应收入记录
        JobSyncService.reconcileAll(context: context)
    }
    
    // MARK: - 清空数据
    static func deleteAllData(context: ModelContext) {
        try? context.delete(model: Expense.self)
        try? context.delete(model: PartTimeJob.self)
        try? context.delete(model: RecognizedItem.self)
    }
}
