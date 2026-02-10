//
//  InboxView.swift
//  Akii Memory
//
//  Created by DoGGle Chen on 2/11/26.
//

import SwiftUI
import SwiftData

struct InboxView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \RecognizedItem.date, order: .reverse) private var items: [RecognizedItem]
    
    var body: some View {
        NavigationStack {
            List {
                if items.isEmpty {
                    ContentUnavailableView("暂无待办", systemImage: "tray", description: Text("截图识别后的取件码会出现在这里"))
                } else {
                    ForEach(items) { item in
                        NavigationLink(destination: InboxDetailView(item: item)) {
                            InboxItemRow(item: item)
                        }
                    }
                    .onDelete(perform: deleteItems)
                }
            }
            .navigationTitle("待办")
            .listStyle(.insetGrouped)
        }
    }
    
    private func deleteItems(at offsets: IndexSet) {
        withAnimation {
            for index in offsets {
                modelContext.delete(items[index])
            }
        }
    }
}

// ✅ 将列表行抽取为单独的 View，处理复杂的显示逻辑
struct InboxItemRow: View {
    let item: RecognizedItem
    
    // 计算属性：判断是否是外卖 (用于换图标)
    private var isFood: Bool {
        let text = (item.title + item.content).lowercased()
        return text.contains("取餐") || text.contains("外卖") || text.contains("美团") || text.contains("饿了么")
    }
    
    // 计算属性：提取位置信息 (从 content 的第一行提取 📍)
    private var locationInfo: String? {
        if item.content.hasPrefix("📍") {
            let firstLine = item.content.components(separatedBy: "\n").first ?? ""
            // 去掉 "📍" 符号，只留文字
            return String(firstLine.dropFirst())
        }
        return nil
    }
    
    var body: some View {
        HStack(spacing: 16) {
            // 1. 左侧图标 (智能切换 📦 或 🍴)
            ZStack {
                RoundedRectangle(cornerRadius: 14)
                    .fill(item.type == .pickup ? (isFood ? Color.orange.opacity(0.1) : Color.blue.opacity(0.1)) : Color.gray.opacity(0.1))
                    .frame(width: 56, height: 56)
                
                Image(systemName: item.type == .pickup ? (isFood ? "fork.knife" : "shippingbox.fill") : "doc.text.fill")
                    .font(.title2)
                    .foregroundStyle(item.type == .pickup ? (isFood ? .orange : .blue) : .gray)
            }
            
            // 2. 右侧信息区
            VStack(alignment: .leading, spacing: 4) {
                if item.type == .pickup {
                    // A. 如果有位置信息 (格口号)，先显示位置标签
                    if let location = locationInfo {
                        Text(location)
                            .font(.caption.bold())
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(isFood ? Color.orange.opacity(0.1) : Color.blue.opacity(0.1))
                            .foregroundStyle(isFood ? .orange : .blue)
                            .clipShape(RoundedRectangle(cornerRadius: 4))
                    }
                    
                    // B. 取件码 (特大号显示)
                    Text(item.title)
                        .font(.system(size: 28, weight: .heavy, design: .rounded))
                        .foregroundStyle(isFood ? .orange : .blue)
                        .lineLimit(1)
                        .minimumScaleFactor(0.6) // 允许长码自动缩小
                    
                } else {
                    // C. 普通文本
                    Text(item.title)
                        .font(.headline)
                        .lineLimit(1)
                        .foregroundStyle(.primary)
                }
                
                // D. 时间戳
                Text(item.date, format: .dateTime.month().day().hour().minute())
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            .padding(.vertical, 4)
        }
    }
}
