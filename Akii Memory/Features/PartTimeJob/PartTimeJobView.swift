//
//  PartTimeJobView.swift
//  Akii Memory
//
//  Created by DoGGle Chen on 2/11/26.
//


import SwiftUI
import SwiftData

struct PartTimeJobView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \PartTimeJob.date, order: .reverse) private var jobs: [PartTimeJob]
    
    // 控制修改备注的弹窗
    @State private var selectedJob: PartTimeJob?

    var body: some View {
        NavigationStack {
            List {
                ForEach(jobs) { job in
                    // ✅ 按钮包裹整个 Row，实现"点进去修改"
                    Button {
                        selectedJob = job
                    } label: {
                        PartTimeJobRow(job: job)
                    }
                    .listRowInsets(EdgeInsets(top: 10, leading: 16, bottom: 10, trailing: 16))
                }
                .onDelete(perform: deleteJob)
            }
            .listStyle(.insetGrouped)
            .navigationTitle("工作收入")
            // ✅ 弹窗修改备注
            .sheet(item: $selectedJob) { job in
                EditPartTimeJobSheet(job: job)
            }
        }
    }
    
    private func deleteJob(at offsets: IndexSet) {
        for index in offsets {
            modelContext.delete(jobs[index])
        }
    }
}

// MARK: - 兼职列表行组件 (调整备注位置)
struct PartTimeJobRow: View {
    let job: PartTimeJob
    
    var body: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 6) {
                // 1. 内容
                Text(job.content)
                    .font(.headline)
                    .foregroundStyle(.primary)
                
                // 2. 日期
                Text(job.date.formatted(.dateTime.month().day().weekday()))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                
                // 3. 挂账对象 + 备注 (显示在同一行或紧随其后)
                HStack(alignment: .top, spacing: 4) {
                    Text("挂账: \(job.payer)")
                        .font(.caption)
                        .foregroundStyle(.blue)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Color.blue.opacity(0.1))
                        .cornerRadius(4)
                    
                    // ✅ 备注紧跟在挂账对象后面
                    if !job.note.isEmpty {
                        Text(job.note)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .padding(.vertical, 2)
                            .lineLimit(2) // 允许显示两行备注
                    }
                }
            }
            
            Spacer()
            
            // 右侧：金额
            VStack(alignment: .trailing) {
                Text("+¥\(String(format: "%.2f", job.income))")
                    .font(.system(.body, design: .rounded))
                    .bold()
                    .foregroundStyle(job.isPaid ? .green : .orange)
                
                Text("\(String(format: "%.1f", job.duration))h")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 4)
    }
}

// MARK: - 修改备注的弹窗
struct EditPartTimeJobSheet: View {
    @Bindable var job: PartTimeJob
    @Environment(\.dismiss) var dismiss
    
    var body: some View {
        NavigationStack {
            Form {
                Section("工作详情 (只读)") {
                    LabeledContent("工作内容", value: job.content)
                    LabeledContent("日期", value: job.date.formatted(date: .abbreviated, time: .omitted))
                    LabeledContent("金额", value: "¥\(String(format: "%.2f", job.income))")
                }
                
                Section("编辑信息") {
                    // ✅ 修改挂账对象
                    HStack {
                        Text("挂账对象")
                        Divider()
                        TextField("输入对象", text: $job.payer)
                    }
                    
                    // ✅ 修改备注 (支持多行)
                    VStack(alignment: .leading) {
                        Text("备注")
                        TextEditor(text: $job.note)
                            .frame(height: 80)
                            .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.gray.opacity(0.2)))
                    }
                }
                
                Section {
                    Toggle("已结款", isOn: $job.isPaid)
                }
            }
            .navigationTitle("编辑工作内容")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完成") { dismiss() }
                }
            }
        }
    }
}
