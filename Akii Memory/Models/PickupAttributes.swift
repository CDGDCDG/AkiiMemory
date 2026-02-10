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
// 所以这个文件必须同时被两个 Target 包含！

struct PickupAttributes: ActivityAttributes {
    
    // 动态数据：会随时间变化 (比如状态更新)
    public struct ContentState: Codable, Hashable {
        var status: String // e.g. "待取件", "请前往窗口"
    }

    // 静态数据：启动后不再变化
    var code: String        // e.g. "8-3902"
    var stationName: String // e.g. "菜鸟驿站 (北门店)"
    var typeName: String    // e.g. "快递" 或 "奶茶"
}