//
//  AkiiMemoView.swift
//  Akii Memory
//
//  Created by DoGGle Chen on 2/12/26.
//

import SwiftUI
import SwiftData

struct AkiiMemoView: View {
    @Environment(\.modelContext) private var modelContext
    // 按照日期倒序排列
    @Query(sort: \RecognizedItem.date, order: .reverse) private var items: [RecognizedItem]
    
    @State private var searchText = ""
    @State private var showScanner = false
    @State private var showPhotoPicker = false
    @State private var selectedItem: RecognizedItem?
    
    // 搜索过滤逻辑
    var filteredItems: [RecognizedItem] {
        if searchText.isEmpty {
            return items
        } else {
            return items.filter {
                $0.title.localizedCaseInsensitiveContains(searchText) ||
                $0.content.localizedCaseInsensitiveContains(searchText)
            }
        }
    }
    
    var body: some View {
        NavigationStack {
            List {
                if filteredItems.isEmpty {
                    ContentUnavailableView(
                        "暂无记忆",
                        systemImage: "brain.head.profile",
                        description: Text(searchText.isEmpty ? "点击右上角 + 开始记录" : "未找到相关内容")
                    )
                    .listRowBackground(Color.clear)
                } else {
                    ForEach(filteredItems) { item in
                        Button {
                            selectedItem = item
                        } label: {
                            HStack(spacing: 16) {
                                // 1. 图标区：根据类型显示不同颜色和图标
                                ZStack {
                                    Circle()
                                        .fill(colorForType(item.type).opacity(0.1))
                                        .frame(width: 48, height: 48)
                                    
                                    Image(systemName: iconForType(item.type))
                                        .font(.title3)
                                        .foregroundStyle(colorForType(item.type))
                                }
                                
                                // 2. 内容预览区：应用视觉净化与摘要算法
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(cleanDisplayTitle(item.title))
                                        .font(.headline)
                                        .lineLimit(1)
                                    
                                    // 摘要算法：解决 OCR 内容过于冗长的问题
                                    Text(makeSummary(from: item.content))
                                        .font(.subheadline)
                                        .foregroundStyle(.secondary)
                                        .lineLimit(1)
                                    
                                    HStack(spacing: 8) {
                                        // 显示精准识别后的日期
                                        Text(item.date.formatted(date: .abbreviated, time: .omitted))
                                        
                                        if item.type == .document && item.content.contains("考试") {
                                            Text("考试")
                                                .font(.caption2)
                                                .padding(.horizontal, 4)
                                                .background(Color.red.opacity(0.1))
                                                .foregroundStyle(.red)
                                                .cornerRadius(4)
                                        }
                                    }
                                    .font(.caption2)
                                    .foregroundStyle(.tertiary)
                                }
                            }
                            .padding(.vertical, 4)
                        }
                        .listRowBackground(Color(uiColor: .secondarySystemGroupedBackground))
                    }
                    .onDelete { indexSet in
                        for index in indexSet {
                            modelContext.delete(filteredItems[index])
                        }
                    }
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle("Akii Memo")
            .searchable(text: $searchText, prompt: "搜索记忆...")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Menu {
                        Button { showScanner = true } label: {
                            Label("扫描文档", systemImage: "doc.viewfinder")
                        }
                        Button { showPhotoPicker = true } label: {
                            Label("从相册导入", systemImage: "photo.on.rectangle")
                        }
                    } label: {
                        Image(systemName: "plus.circle.fill").font(.title2)
                    }
                }
            }
            .sheet(item: $selectedItem) { item in
                NavigationStack {
                    MemoDetailView(item: item)
                }
            }
        }
    }
    
    // MARK: - 🧠 净化与摘要辅助逻辑
    
    /// 清洗标题中的杂乱符号
    private func cleanDisplayTitle(_ title: String) -> String {
        let forbidden = ["¥", ":", "：", " ", "-", ">", "📌", "✅"]
        var clean = title
        for char in forbidden {
            clean = clean.replacingOccurrences(of: char, with: "")
        }
        return clean.isEmpty ? "未命名记忆" : clean
    }
    
    /// 生成单行内容摘要，防止列表冗长
    private func makeSummary(from content: String) -> String {
        // 过滤掉换行符，将全文转为单行
        let singleLine = content.replacingOccurrences(of: "\n", with: " ")
            .trimmingCharacters(in: .whitespaces)
        
        // 特殊场景提示
        if singleLine.contains("考试") { return "检测到考试相关安排" }
        if singleLine.contains("取件") { return "包含取件码信息" }
        
        // 截取前 35 个字符
        return singleLine.count > 35 ? singleLine.prefix(35) + "..." : singleLine
    }
    
    // MARK: - 类型图标与颜色适配
    
    private func iconForType(_ type: RecognizedItemType) -> String {
        switch type {
        case .pickupCode: return "shippingbox.fill"
        case .document: return "doc.text.fill"
        case .standard: return "sparkles"
        }
    }
    
    private func colorForType(_ type: RecognizedItemType) -> Color {
        switch type {
        case .pickupCode: return .blue
        case .document: return .orange
        case .standard: return .purple
        }
    }
}
