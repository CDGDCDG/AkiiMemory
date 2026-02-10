//
//  InboxDetailView.swift
//  Akii Memory
//
//  Created by DoGGle Chen on 2/11/26.
//


import SwiftUI
import SwiftData

struct InboxDetailView: View {
    @Bindable var item: RecognizedItem
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        Form {
            // 1. 关键信息编辑区
            Section(header: Text("关键信息 (取件码/标题)")) {
                TextField("例如: 7-2-3011", text: $item.title)
                    .font(.system(.title2, design: .rounded).bold())
                    .foregroundStyle(item.type == .pickup ? .blue : .primary)
            }
            
            // 2. 完整内容展示区
            Section(header: Text("完整识别内容")) {
                TextEditor(text: $item.content)
                    .frame(height: 150)
                    .font(.body)
                    .foregroundStyle(.secondary)
            }
            
            // 3. 时间
            Section {
                DatePicker("创建时间", selection: $item.date, displayedComponents: [.date, .hourAndMinute])
            }
            
            // 4. 操作
            Section {
                Button(role: .destructive) {
                    modelContext.delete(item)
                    dismiss()
                } label: {
                    Label("删除此条目", systemImage: "trash")
                        .frame(maxWidth: .infinity)
                }
            }
        }
        .navigationTitle("详情")
        .navigationBarTitleDisplayMode(.inline)
    }
}
