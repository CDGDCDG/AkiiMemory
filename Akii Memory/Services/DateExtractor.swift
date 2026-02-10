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
                    
                    events.append(ExtractedEvent(title: title, date: date))
                }
            }
        }
        
        return events
    }
}
