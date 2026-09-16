//
//  PartTimeDetailSheet.swift
//  Akii Memory
//
//  Created by DoGGle Chen on 2/11/26.
//


import SwiftUI
import SwiftData

struct PartTimeDetailSheet: View {
    @Bindable var job: PartTimeJob // ✅ 使用 Bindable 实现自动双向绑定
    @Environment(\.dismiss) var dismiss
    @Environment(\.modelContext) private var modelContext
    
    var body: some View {
        NavigationStack {
            Form {
                // 第一部分：核心信息
                Section("工作信息") {
                    HStack {
                        Label("工作内容", systemImage: "briefcase")
                            .foregroundStyle(.blue)
                        TextField("输入工作内容", text: $job.content)
                            .multilineTextAlignment(.trailing)
                    }
                    
                    DatePicker(selection: $job.date, displayedComponents: [.date]) {
                        Label("日期", systemImage: "calendar")
                            .foregroundStyle(.red)
                    }
                }
                
                // 第二部分：款项与工时
                Section("款项详情") {
                    HStack {
                        Label("挂账对象", systemImage: "person.text.rectangle")
                            .foregroundStyle(.orange)
                        TextField("例如：XX公司", text: $job.payer)
                            .multilineTextAlignment(.trailing)
                    }
                    
                    if job.type == .workStudy {
                        HStack {
                            Label("工时 (小时)", systemImage: "clock")
                                .foregroundStyle(.purple)
                            TextField("时长", value: $job.duration, format: .number)
                                .keyboardType(.decimalPad)
                                .multilineTextAlignment(.trailing)
                        }
                        
                        LabeledContent {
                            Text("¥\(String(format: "%.2f", job.income))")
                                .bold()
                        } label: {
                            Label("预计收入", systemImage: "yensign.circle.fill")
                                .foregroundStyle(.green)
                        }
                    } else {
                        // 其他兼职允许直接修改金额
                        HStack {
                            Label("收入金额", systemImage: "yen.circle")
                                .foregroundStyle(.green)
                            TextField("金额", value: $job.customIncome, format: .number)
                                .keyboardType(.decimalPad)
                                .multilineTextAlignment(.trailing)
                        }
                    }
                    
                    Toggle(isOn: $job.isPaid) {
                        Label("已结款", systemImage: job.isPaid ? "checkmark.circle.fill" : "circle")
                            .foregroundStyle(job.isPaid ? .green : .gray)
                    }
                }
                
                // 第三部分：备注 (大文本框)
                Section("备注") {
                    ZStack(alignment: .topLeading) {
                        if job.note.isEmpty {
                            Text("点击添加详细备注...")
                                .foregroundStyle(.secondary)
                                .padding(.top, 8)
                                .padding(.leading, 5)
                        }
                        TextEditor(text: $job.note)
                            .frame(minHeight: 100)
                    }
                }
                
                // 底部信息
                Section {
                    LabeledContent("记录创建时间", value: job.date.formatted(date: .long, time: .shortened))
                        .foregroundStyle(.secondary)
                        .font(.caption)
                }
            }
            .navigationTitle("工作详情")
            .navigationBarTitleDisplayMode(.inline)
            .onChange(of: job.isPaid) { _, newValue in
                // 结款状态变化时，自动同步进账到记账板块
                JobSyncService.syncExpense(for: job, context: modelContext)
            }
            .onChange(of: job.duration) { _, _ in
                if job.isPaid { JobSyncService.syncExpense(for: job, context: modelContext) }
            }
            .onChange(of: job.customIncome) { _, _ in
                if job.isPaid { JobSyncService.syncExpense(for: job, context: modelContext) }
            }
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完成") {
                        dismiss()
                    }
                }
            }
        }
    }
}
