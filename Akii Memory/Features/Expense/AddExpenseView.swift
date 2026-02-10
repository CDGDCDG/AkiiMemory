//
//  AddExpenseView.swift
//  Akii Memory
//
//  Created by DoGGle Chen on 2/12/26.
//

import SwiftUI
import SwiftData

struct AddExpenseView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    
    @State private var amount: String = ""
    @State private var category: String = "餐饮" // ✅ 修复：直接使用 String
    @State private var date: Date = .now
    @State private var note: String = ""
    @State private var type: ExpenseType = .expense
    
    // 常用分类列表
    let categories = ["餐饮", "交通", "购物", "娱乐", "居住", "医疗", "教育", "工作", "理财", "其他"]
    
    var body: some View {
        NavigationStack {
            Form {
                Section("基本信息") {
                    Picker("类型", selection: $type) {
                        ForEach(ExpenseType.allCases) { type in
                            Text(type.rawValue).tag(type)
                        }
                    }
                    .pickerStyle(.segmented)
                    
                    HStack {
                        Text("金额")
                        Spacer()
                        TextField("0.00", text: $amount)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                    }
                    
                    Picker("分类", selection: $category) {
                        ForEach(categories, id: \.self) { cat in
                            Text(cat).tag(cat)
                        }
                    }
                }
                
                Section("详情") {
                    DatePicker("日期", selection: $date)
                    TextField("备注", text: $note)
                }
            }
            .navigationTitle("新增账单")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        save()
                    }
                    .disabled(amount.isEmpty)
                }
            }
        }
    }
    
    private func save() {
        guard let amountValue = Double(amount) else { return }
        
        // ✅ 核心修复：严格匹配参数顺序
        // amount -> category -> date -> note -> type -> imageData -> content
        let newExpense = Expense(
            amount: amountValue,
            category: category,
            date: date,        // ✅ date 在前
            note: note,        // ✅ note 在后
            type: type,
            imageData: nil,    // 此处为手动新增，暂无图片
            content: ""        // 此处为手动新增，暂无 OCR 内容
        )
        
        context.insert(newExpense)
        dismiss()
    }
}
