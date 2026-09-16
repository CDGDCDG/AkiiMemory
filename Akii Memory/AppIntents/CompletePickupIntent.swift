//
//  CompletePickupIntent.swift
//  Akii Memory
//
//  Created by DoGGle Chen on 9/16/26.
//

import AppIntents
import ActivityKit

// MARK: - 餐饮取餐码「已完成」按钮 (App Target 实现)
// 与 widget target 中的同名 intent 配套。
// LiveActivityIntent 的 button 会在 App 进程中执行 perform()，
// 因此这里可以真正调用 end 结束灵动岛常驻显示。

struct CompletePickupIntent: LiveActivityIntent {
    static var title: LocalizedStringResource = "完成取餐"
    static var description = IntentDescription("结束餐饮取餐码的灵动岛显示")

    init() {}

    func perform() async throws -> some IntentResult {
        await CompletePickupIntent.endPersistentPickup()
        return .result()
    }

    // 结束所有常驻的餐饮取餐码实时活动（安全起见遍历全部，防止跨进程遗漏）
    private static func endPersistentPickup() async {
        await LiveActivityManager.shared.endAllFoodPickups()
    }
}