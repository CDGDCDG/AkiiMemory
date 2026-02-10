//
//  RootTabView.swift
//  Akii Memory
//
//  Created by DoGGle Chen on 2/11/26.
//


import SwiftUI
import SwiftData

struct RootTabView: View {
    // MARK: - 状态管理
    // 使用 State 变量控制当前选中的标签，默认设置为 1 (Akii Memo)
    @State private var selectedTab: Int = 1
    
    var body: some View {
        TabView(selection: $selectedTab) {
            
            // 1. 记账页面
            ExpenseView()
                .tabItem {
                    // ✅ 修复：确保 systemImage 名称正确
                    Label("记账", systemImage: "yensign.circle.fill")
                }
                .tag(0)
            
            // 2. Akii Memo (设置为开屏首页)
            AkiiMemoView()
                .tabItem {
                    Label("Akii", systemImage: "leaf.fill")
                }
                .tag(1) // ✅ 对应默认值 selectedTab = 1
            
            // 3. 兼职页面
            PartTimeListView()
                .tabItem {
                    Label("工作", systemImage: "briefcase.fill")
                }
                .tag(2)
            
            // 4. 设置页面 (找回消失的设置)
            SettingsView()
                .tabItem {
                    Label("设置", systemImage: "gearshape.fill")
                }
                .tag(3)
        }
        // 设置全局的主题色（可选，根据你的设计风格调整）
        .accentColor(.blue)
    }
}

#Preview {
    ContentView()
        .modelContainer(for: [RecognizedItem.self, Expense.self, PartTimeJob.self], inMemory: true)
}
