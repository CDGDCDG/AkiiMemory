//
//  ExtractedEvent.swift
//  Akii Memory
//
//  Created by DoGGle Chen on 2/12/26.
//


import Foundation

struct ExtractedEvent: Identifiable {
    let id = UUID()
    let title: String
    let date: Date
    /// 是否包含具体时间（如 14:00 / 下午3点）
    /// 仅识别到日期而无具体时间时，信息不足 → 建议加入提醒事项而非日历
    var hasTime: Bool = true
}

class DateExtractor {
    
    // 从文本中提取所有可能的日期和时间
    static func extractEvents(from text: String) -> [ExtractedEvent] {
        var events: [ExtractedEvent] = []
        let detector = try? NSDataDetector(types: NSTextCheckingResult.CheckingType.date.rawValue)
        
        // 在整个文本中寻找日期
        detector?.enumerateMatches(in: text, range: NSRange(location: 0, length: text.utf16.count)) { (result, _, _) in
            if let date = result?.date {
                // 过滤掉过于久远的日期（比如识别到了2010年），只保留最近或未来的
                if date > Date().addingTimeInterval(-60 * 60 * 24 * 30) { // 过去30天以内的
                    
                    // 尝试获取上下文作为标题（取日期所在行的文字）
                    let range = Range(result!.range, in: text)!
                    let lineRange = text.lineRange(for: range)
                    let lineText = String(text[lineRange]).trimmingCharacters(in: .whitespacesAndNewlines)
                    
                    // 如果整行太长，截取一部分；如果太短，用默认标题
                    let title = lineText.isEmpty ? "识别到的日程" : (lineText.count > 20 ? String(lineText.prefix(20)) : lineText)

                    // 判断匹配的这段文字里是否包含具体时间（决定「加入日历」还是「设为提醒」）
                    let matched = String(text[range])
                    let hasTime = hasExplicitTime(in: matched)

                    events.append(ExtractedEvent(title: title, date: date, hasTime: hasTime))
                }
            }
        }
        
        return events
    }

    /// 判断一段文本是否包含明确的钟点（HH:MM、下午3点、9时等）
    static func hasExplicitTime(in text: String) -> Bool {
        let lower = text.lowercased()
        // 1) 数字冒号数字 (14:30 / 14：30)
        if lower.range(of: #"\d{1,2}[:：]\d{1,2}"#, options: .regularExpression) != nil { return true }
        // 2) 数字+点/时/点半 (下午3点 / 9点半 / 12时)
        if lower.range(of: #"\d{1,2}\s*(点|点半|时)"#, options: .regularExpression) != nil { return true }
        // 3) 时间段前缀
        if ["上午", "中午", "下午", "晚上", "凌晨"].contains(where: { lower.contains($0) }) { return true }
        // 4) am / pm
        if lower.contains("am") || lower.contains("pm") { return true }
        return false
    }
}
