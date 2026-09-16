//
//  CompletePickupIntent.swift
//  AkiiMemoryWidget
//
//  Created by DoGGle Chen on 9/16/26.
//

import AppIntents
import WidgetKit

// MARK: - 餐饮取餐码「已完成」按钮
// 常驻的餐饮取餐码灵动岛会显示一个「已完成」按钮，点击后结束该实时活动。
// 注意：intent 必须同时存在于「widget target」与「app target」，
// 系统会在 App 进程内执行 perform()，从而真正结束灵动岛。
// 本文件属于 widget target，只负责让 Button(intent:) 能编译通过。

struct CompletePickupIntent: LiveActivityIntent {
    static var title: LocalizedStringResource = "完成取餐"
    static var description = IntentDescription("结束餐饮取餐码的灵动岛显示")

    init() {}

    func perform() async throws -> some IntentResult {
        // 真正的结束逻辑在 app target 的对应实现里执行（live activity button 在 App 进程中运行）
        return .result()
    }
}