//
//  ContentView.swift
//  Akii Memory
//
//  Created by DoGGle Chen on 2/11/26.
//

import SwiftUI
import SwiftData

struct ContentView: View {
    // ContentView 作为 App 的默认视图
    // 在我们的架构中，它负责加载真正的业务主页：RootTabView
    
    var body: some View {
        RootTabView()
    }
}

// MARK: - Preview
// 这里的预览代码非常重要，它模拟了一个内存数据库
// 让你在 Xcode 右侧不用跑模拟器就能看到界面

#Preview {
    ContentView()
        .modelContainer(for: [
            RecognizedItem.self,
            Expense.self,
            PartTimeJob.self
        ], inMemory: true)
}
