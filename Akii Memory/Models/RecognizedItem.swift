//
//  RecognizedItem.swift
//  Akii Memory
//
//  Created by DoGGle Chen on 2/11/26.
//


import Foundation
import SwiftData

// ✅ 1. 更新枚举，补充缺少的类型
enum RecognizedItemType: String, Codable, CaseIterable, Identifiable {
    case standard = "记忆"      // 普通 Memo
    case pickupCode = "取件码"  // 取件码
    case document = "文档"      // 包含日程、会议等长文本
    
    var id: String { self.rawValue }
}

@Model
final class RecognizedItem {
    @Attribute(.unique) var id: UUID
    var title: String
    var content: String
    var date: Date
    var type: RecognizedItemType
    @Attribute(.externalStorage) var imageData: Data?
    var note: String
    
    // ✅ 2. 明确初始化顺序，匹配报错提示的期望顺序：
    // title -> content -> date -> type -> imageData -> note
    init(
        title: String,
        content: String,
        date: Date = .now,
        type: RecognizedItemType = .standard,
        imageData: Data? = nil,
        note: String = ""
    ) {
        self.id = UUID()
        self.title = title
        self.content = content
        self.date = date
        self.type = type
        self.imageData = imageData
        self.note = note
    }
}
