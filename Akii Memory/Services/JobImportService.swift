import SwiftUI
import SwiftData

@MainActor
final class JobImportService {
    
    // MARK: - 核心：CSV 导入逻辑
    static func importFromCSV(_ csvString: String, context: ModelContext) -> Int {
        // 1. 分行并过滤空行
        let lines = csvString.components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        
        var importCount = 0
        
        for (_, line) in lines.enumerated() {
            // 根据你提供的 CSV，第一行已经是数据，没有表头则不需要 continue
            // 如果你的 CSV 有表头（日期,内容...），请保留下面这行：
            // if index == 0 { continue }

            let columns = parseCSVLine(line)
            
            // 必须至少有日期、内容、工时、付款方、备注、类型 6列数据
            guard columns.count >= 6 else { continue }
            
            // 3. 解析日期 (格式: 2025-05-01)
            let dateFormatter = DateFormatter()
            dateFormatter.dateFormat = "yyyy-MM-dd"
            let date = dateFormatter.date(from: columns[0]) ?? Date()
            
            // 4. 获取工时 (Index 2)
            let duration = Double(columns[2].filter { "0123456789.".contains($0) }) ?? 0.0
            
            // 5. 🔥 关键修复：识别类型 (Index 5)
            let typeString = columns[5]
            let type: PartTimeJobType = typeString.contains("其他") ? .other : .workStudy
            
            // 6. 🔥 关键修复：从第 8 列 (Index 7) 提取金额
            var customIncome: Double? = nil
            if columns.indices.contains(7) {
                let amountString = columns[7].filter { "0123456789.".contains($0) }
                if !amountString.isEmpty {
                    customIncome = Double(amountString)
                }
            }
            
            // 如果判定是其他兼职但 customIncome 仍为空，且 duration > 0，
            // 可能是数据填在了第 7 列，这里做个兜底
            if type == .other && customIncome == nil && columns.indices.contains(6) {
                 let fallbackAmount = columns[6].filter { "0123456789.".contains($0) }
                 customIncome = Double(fallbackAmount)
            }
            
            // 7. 解析结账状态 (Index 6)
            let isPaid = columns.indices.contains(6) ?
                (columns[6].lowercased().contains("true") || columns[6] == "1" || columns[6].contains("已结")) : false
            
            // 8. 创建并插入
            let job = PartTimeJob(
                date: date,
                content: columns[1],
                duration: duration,
                payer: columns[3],
                note: columns[4],
                type: type,
                customIncome: customIncome,
                isPaid: isPaid
            )
            
            context.insert(job)
            // 对于导入即为「已结款」的记录，同步到记账板块
            JobSyncService.syncExpense(for: job, context: context)
            importCount += 1
        }
        
        try? context.save()
        return importCount
    }

    // 辅助方法：解析 CSV 行
    private static func parseCSVLine(_ line: String) -> [String] {
        var result: [String] = []
        var current = ""
        var inQuotes = false
        
        for char in line {
            if char == "\"" {
                inQuotes.toggle()
            } else if char == "," && !inQuotes {
                result.append(current.trimmingCharacters(in: .whitespaces))
                current = ""
            } else {
                current.append(char)
            }
        }
        result.append(current.trimmingCharacters(in: .whitespaces))
        return result
    }
    
    // 原有的添加方法保持不变，返回创建的工作以便调用方同步记账
    static func addJob(content: String, duration: Double, payer: String, note: String, type: PartTimeJobType, customIncome: Double?, isPaid: Bool, date: Date = Date(), context: ModelContext) -> PartTimeJob {
        let newJob = PartTimeJob(date: date, content: content, duration: duration, payer: payer, note: note, type: type, customIncome: customIncome, isPaid: isPaid)
        context.insert(newJob)
        // 创建即同步收入到记账板块
        JobSyncService.syncExpense(for: newJob, context: context)
        return newJob
    }
}
