//
//  AllItemsView.swift
//  Akii Memory
//
//  Created by DoGGle Chen on 2/12/26.
//

import SwiftUI
import SwiftData

struct AllItemsView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \RecognizedItem.date, order: .reverse) private var items: [RecognizedItem]
    
    @State private var selectedItem: RecognizedItem?
    @State private var searchText = ""
    
    var filteredItems: [RecognizedItem] {
        if searchText.isEmpty {
            return items
        } else {
            return items.filter { $0.title.localizedCaseInsensitiveContains(searchText) || $0.content.localizedCaseInsensitiveContains(searchText) }
        }
    }
    
    var body: some View {
        NavigationStack {
            List {
                ForEach(filteredItems) { item in
                    Button {
                        selectedItem = item
                    } label: {
                        HStack(spacing: 16) {
                            // ✅ 修复：这里改为调用函数获取图标和颜色
                            ZStack {
                                Circle()
                                    .fill(colorForType(item.type).opacity(0.1))
                                    .frame(width: 40, height: 40)
                                
                                Image(systemName: iconForType(item.type))
                                    .foregroundStyle(colorForType(item.type))
                            }
                            
                            VStack(alignment: .leading, spacing: 4) {
                                Text(item.title)
                                    .font(.headline)
                                    .lineLimit(1)
                                
                                Text(item.date.formatted(date: .abbreviated, time: .omitted))
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                    .swipeActions {
                        Button(role: .destructive) {
                            modelContext.delete(item)
                        } label: {
                            Label("删除", systemImage: "trash")
                        }
                    }
                }
            }
            .navigationTitle("全部记忆")
            .searchable(text: $searchText, prompt: "搜索全部...")
            .sheet(item: $selectedItem) { item in
                NavigationStack {
                    MemoDetailView(item: item)
                }
            }
        }
    }
    
    // MARK: - ✅ 核心修复：定义缺失的图标逻辑
    
    private func iconForType(_ type: RecognizedItemType) -> String {
        switch type {
        case .pickupCode:
            return "shippingbox.fill"
        case .document:
            return "doc.text.fill"
        case .todo:
            return "checklist"
        case .bill:
            return "receipt.fill"
        case .standard:
            return "sparkles"
        }
    }
    
    private func colorForType(_ type: RecognizedItemType) -> Color {
        switch type {
        case .pickupCode:
            return .blue
        case .document:
            return .orange
        case .todo:
            return .red
        case .bill:
            return .green
        case .standard:
            return .purple
        }
    }
}
