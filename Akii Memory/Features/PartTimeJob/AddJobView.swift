//
//  AddJobView.swift
//  Akii Memory
//
//  Created by DoGGle Chen on 2/11/26.
//

import SwiftUI
import SwiftData

struct AddJobView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    
    // MARK: - 表单状态
    @State private var content: String = ""
    @State private var duration: Double = 2.0 // 默认2小时
    @State private var payer: String = "学校"   // 默认挂账单位
    @State private var note: String = ""
    @State private var type: PartTimeJobType = .workStudy // ✅ 修复类型: JobType -> PartTimeJobType
    @State private var customIncome: String = "" // 手动输入金额（字符串方便处理）
    @State private var date: Date = Date()
    @State private var isPaid: Bool = false
    
    // 预设选项 (方便快速选择)
    let payerOptions = ["学校", "图书馆", "学院办公室", "校外"]
    let contentOptions = ["值班", "整理资料", "监考", "助教", "摄影服务"]
    
    var body: some View {
        NavigationStack {
            Form {
                // MARK: - 1. 基本信息
                Section("工作详情") {
                    Picker("类型", selection: $type) {
                        // ✅ 修复 Picker 循环: 使用 PartTimeJobType.allCases
                        ForEach(PartTimeJobType.allCases) { type in
                            Text(type.rawValue).tag(type)
                        }
                    }
                    .pickerStyle(.segmented)
                    
                    // 日期选择
                    DatePicker("日期", selection: $date, displayedComponents: [.date, .hourAndMinute])
                    
                    // 内容输入 (带推荐)
                    HStack {
                        TextField("工作内容 (如: 图书馆值班)", text: $content)
                        
                        Menu {
                            ForEach(contentOptions, id: \.self) { option in
                                Button(option) { content = option }
                            }
                        } label: {
                            Image(systemName: "chevron.down.circle")
                                .foregroundStyle(.blue)
                        }
                    }
                }
                
                // MARK: - 2. 工时与收入
                Section("工时与收入") {
                    if type == .workStudy {
                        // 勤工俭学: 输入时长 -> 自动算钱
                        Stepper(value: $duration, in: 0.5...24, step: 0.5) {
                            HStack {
                                Text("工时")
                                Spacer()
                                Text("\(String(format: "%.1f", duration)) 小时")
                                    .foregroundStyle(.secondary)
                            }
                        }
                        
                        // 自动计算展示
                        HStack {
                            Text("预估收入")
                            Spacer()
                            Text("¥\(String(format: "%.1f", duration * 24.0))") // 假设24元/时
                                .foregroundStyle(.green)
                                .bold()
                        }
                        
                        // 挂账单位选择
                        HStack {
                            Text("挂账单位")
                            Spacer()
                            Menu {
                                ForEach(payerOptions, id: \.self) { option in
                                    Button(option) { payer = option }
                                }
                            } label: {
                                Text(payer.isEmpty ? "选择" : payer)
                                    .foregroundStyle(payer.isEmpty ? .gray : .primary)
                            }
                        }
                        
                    } else {
                        // ✅ 其他工作: 手动输入金额 (.other 是 PartTimeJobType 的成员)
                        TextField("收入金额 (¥)", text: $customIncome)
                            .keyboardType(.decimalPad)
                        
                        TextField("付款方/单位", text: $payer)
                    }
                    
                    // 结款状态
                    Toggle("已结款", isOn: $isPaid)
                }
                
                // MARK: - 3. 备注
                Section("备注") {
                    TextField("选填", text: $note)
                }
            }
            .navigationTitle("记一笔工作")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        saveJob()
                    }
                    .disabled(content.isEmpty)
                }
            }
        }
    }
    
    // MARK: - 保存逻辑
    private func saveJob() {
        let finalIncome = Double(customIncome)

        // 调用 Service (注意参数顺序: date -> content -> duration -> payer -> note -> type...)
        // addJob 内部会在 isPaid 时自动同步进账到记账板块，返回创建的兼职记录
        let _ = JobImportService.addJob(
            content: content,
            duration: duration,
            payer: payer,
            note: note,
            type: type, // ✅ 传入 PartTimeJobType
            customIncome: finalIncome,
            isPaid: isPaid,
            date: date,
            context: modelContext
        )

        dismiss()
    }
}

#Preview {
    AddJobView()
}
