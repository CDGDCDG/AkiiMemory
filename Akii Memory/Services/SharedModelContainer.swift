//
//  SharedModelContainer.swift
//  Akii Memory
//
//  Created by DoGGle Chen on 2/12/26.
//

import Foundation
import SwiftData

// ✅ 全局共享的 ModelContainer（App 与 AppIntent 唯一的数据源）
// 确保只包含当前存在的模型：RecognizedItem, Expense, PartTimeJob
// 关键：与 @main App 使用完全相同的 App Group 存储路径，
// 否则 Shortcut / AppIntent 写入的会是另一个数据库（swiftdata.swiftdata）。
public var sharedModelContainer: ModelContainer = {
    let schema = Schema([
        RecognizedItem.self,
        Expense.self,
        PartTimeJob.self
    ])

    let appGroupID = AppConstants.appGroupID
    let modelConfiguration: ModelConfiguration

    if let containerURL = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroupID) {
        let databaseURL = containerURL.appendingPathComponent("default.store")
        modelConfiguration = ModelConfiguration(url: databaseURL, allowsSave: true)
    } else {
        modelConfiguration = ModelConfiguration(isStoredInMemoryOnly: false)
    }

    do {
        return try ModelContainer(for: schema, configurations: [modelConfiguration])
    } catch {
        fatalError("Could not create ModelContainer: \(error)")
    }
}()