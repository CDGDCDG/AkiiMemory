//
//  SharedModelContainer.swift
//  Akii Memory
//
//  Created by DoGGle Chen on 2/12/26.
//

import Foundation
import SwiftData

// ✅ 全局共享的 ModelContainer
// 确保只包含当前存在的模型：RecognizedItem, Expense, PartTimeJob
public var sharedModelContainer: ModelContainer = {
    let schema = Schema([
        RecognizedItem.self,
        Expense.self,
        PartTimeJob.self
    ])
    let modelConfiguration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)

    do {
        return try ModelContainer(for: schema, configurations: [modelConfiguration])
    } catch {
        fatalError("Could not create ModelContainer: \(error)")
    }
}()
