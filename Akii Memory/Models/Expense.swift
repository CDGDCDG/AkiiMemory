//
//  Expense.swift
//  Akii Memory
//
//  Created by DoGGle Chen on 2/12/26.
//

import Foundation
import SwiftData

enum ExpenseType: String, Codable, CaseIterable, Identifiable {
    case expense = "支出"
    case income = "收入"
    var id: String { self.rawValue }
}

@Model
final class Expense {
    @Attribute var id: UUID
    var amount: Double
    var category: String
    var date: Date
    var note: String
    var type: ExpenseType
    
    // ✅ 交易明细增强
    var merchant: String?       // 交易对象：如“Apple”、“星巴克”
    var paymentSource: String?  // 支付方式：如“工商银行(1234)”、“微信余额”
    
    // ✅ 支持图片和详细 OCR 内容
    @Attribute(.externalStorage) var imageData: Data?
    var content: String

    init(
        id: UUID = UUID(),
        amount: Double,
        category: String,
        date: Date = .now,
        note: String = "",
        type: ExpenseType = .expense,
        merchant: String? = nil,
        paymentSource: String? = nil,
        imageData: Data? = nil,
        content: String = ""
    ) {
        self.id = id
        self.amount = amount
        self.category = category
        self.date = date
        self.note = note
        self.type = type
        self.merchant = merchant
        self.paymentSource = paymentSource
        self.imageData = imageData
        self.content = content
    }
}
