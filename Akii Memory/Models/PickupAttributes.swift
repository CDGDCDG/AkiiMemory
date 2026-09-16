//
//  PickupAttributes.swift
//  Akii Memory
//
//  Created by DoGGle Chen on 2/11/26.
//


import ActivityKit
import Foundation

// MARK: - Pickup Attributes
// 这个结构体定义了灵动岛显示什么数据。
// 主 App 用它来发送数据，Widget Extension 用它来接收数据。
// 所以这个文件必须同时被两个 Target 包含！(主 App 与 AkiiMemoryWidget 各一份，内容必须保持一致)
// 注意：app 默认 MainActor 隔离，纯数据类型需声明为 nonisolated，才能在并发上下文中安全使用 (Swift 6)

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