//
//  PickupAttributes.swift
//  AkiiMemoryWidget
//
//  Created by DoGGle Chen on 9/16/26.
//


import ActivityKit
import Foundation

// MARK: - Pickup Attributes
// ⚠️ 注意：此文件必须与主 App 中的「Akii Memory/Akii Memory/Models/PickupAttributes.swift」保持完全一致！
// ActivityKit 通过类型名跨进程匹配，两处不一致会导致灵动岛无法显示。

nonisolated struct PickupAttributes: ActivityAttributes {

    // 动态数据：会随时间变化 (比如状态更新)
    nonisolated public struct ContentState: Codable, Hashable {
        var status: String // e.g. "待取件", "请前往窗口", "已保存到我的记忆"
    }

    // 静态数据：启动后不再变化
    var code: String        // 主标题，如取件码 "8-3902"、待办标题、导入数量
    var stationName: String // 副标题，如 "菜鸟驿站 (北门店)" 或内容摘要
    var typeName: String    // 类别名称，如 "取件码"、"待办"、"导入完成"
    var symbolName: String  // 图标 (SF Symbol 名称)，如 "shippingbox.fill"、"checklist"、"checkmark.circle.fill"
    var persistent: Bool = false    // 常驻显示标志：餐饮取餐码 = true，保留显示并显示「已完成」按钮，直到用户点击关闭
}

// MARK: - 预览数据 (仅用于 Xcode Preview)
extension PickupAttributes {
    static var preview: PickupAttributes {
        PickupAttributes(
            code: "8-3902",
            stationName: "菜鸟驿站 (北门店)",
            typeName: "取件码",
            symbolName: "shippingbox.fill",
            persistent: false
        )
    }
}

extension PickupAttributes.ContentState {
    static var preview: PickupAttributes.ContentState {
        .init(status: "请尽快取件")
    }
}