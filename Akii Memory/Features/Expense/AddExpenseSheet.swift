//
//  AddExpenseSheet.swift
//  Akii Memory
//
//  Created by DoGGle Chen on 2/12/26.
//

import SwiftUI
import SwiftData
import PhotosUI

struct AddExpenseSheet: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    
    // 表单状态
    @State private var type: ExpenseType = .expense
    @State private var amount: Double? // 使用可选值以便显示 placeholder
    @State private var category: String = ""
    @State private var date: Date = .now
    @State private var note: String = ""
    
    // 图片选择状态
    @State private var selectedItem: PhotosPickerItem?
    @State private var selectedImageData: Data?
    
    // 常用分类 (可根据需要扩展)
    let categories = ["餐饮", "交通", "购物", "娱乐", "居住", "医疗", "教育", "工作", "理财", "其他"]
    
    var body: some View {
        NavigationStack {
            Form {
                // 1. 类型与金额
                Section {
                    Picker("类型", selection: $type) {
                        ForEach(ExpenseType.allCases) { type in
                            Text(type.rawValue).tag(type)
                        }
                    }
                    .pickerStyle(.segmented)
                    
                    HStack {
                        Text("¥")
                            .font(.title2)
                            .foregroundStyle(.secondary)
                        TextField("0.00", value: $amount, format: .number.precision(.fractionLength(2)))
                            .keyboardType(.decimalPad)
                            .font(.largeTitle)
                            .bold()
                    }
                    .padding(.vertical, 8)
                }
                
                // 2. 分类与日期
                Section {
                    // 分类选择器 + 自定义输入
                    Picker("分类", selection: $category) {
                        Text("请选择").tag("")
                        ForEach(categories, id: \.self) { cat in
                            Text(cat).tag(cat)
                        }
                    }
                    
                    // 如果选择了分类，也可以手动修改
                    if !category.isEmpty {
                        HStack {
                            Text("自定义")
                                .foregroundStyle(.secondary)
                            TextField("输入分类名称", text: $category)
                                .multilineTextAlignment(.trailing)
                        }
                    }
                    
                    DatePicker("日期", selection: $date, displayedComponents: [.date, .hourAndMinute])
                }
                
                // 3. 备注与图片
                Section {
                    TextField("备注", text: $note)
                    
                    // 图片选择器
                    PhotosPicker(selection: $selectedItem, matching: .images, photoLibrary: .shared()) {
                        HStack {
                            Label("添加凭证/小票", systemImage: "paperclip")
                            Spacer()
                            if let selectedImageData, let uiImage = UIImage(data: selectedImageData) {
                                Image(uiImage: uiImage)
                                    .resizable()
                                    .scaledToFill()
                                    .frame(width: 40, height: 40)
                                    .clipShape(RoundedRectangle(cornerRadius: 6))
                            } else {
                                Text("未选择")
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                    .onChange(of: selectedItem) { oldValue, newValue in
                        Task {
                            if let data = try? await newValue?.loadTransferable(type: Data.self) {
                                selectedImageData = data
                            }
                        }
                    }
                    
                    // 如果有图片，显示删除按钮
                    if selectedImageData != nil {
                        Button(role: .destructive) {
                            selectedItem = nil
                            selectedImageData = nil
                        } label: {
                            Text("移除图片")
                        }
                    }
                }
            }
            .navigationTitle("记一笔")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        saveExpense()
                    }
                    .disabled(amount == nil || category.isEmpty)
                }
            }
        }
    }
    
    // MARK: - 保存逻辑
    private func saveExpense() {
        guard let validAmount = amount else { return }
        
        // ✅ 核心修复：严格按照 Expense.swift 的 init 顺序
        // amount -> category -> date -> note -> type -> imageData -> content
        let newExpense = Expense(
            amount: validAmount,
            category: category,
            date: date,          // ✅ date 在 note 之前
            note: note,          // ✅ note 在 date 之后
            type: type,
            imageData: selectedImageData,
            content: ""          // 手动记账没有 OCR 内容，传空字符串
        )
        
        context.insert(newExpense)
        try? context.save()
        dismiss()
    }
}
