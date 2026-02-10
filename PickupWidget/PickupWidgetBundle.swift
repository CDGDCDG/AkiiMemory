//
//  PickupWidgetBundle.swift
//  PickupWidget
//
//  Created by DoGGle Chen on 2/11/26.
//

import WidgetKit
import SwiftUI

// MARK: - Widget Bundle
// 这是 Extension 的唯一真正入口 (@main)
// 它负责告诉系统：这个插件包里包含哪些小组件

@main
struct PickupWidgetBundle: WidgetBundle {
    
    var body: some Widget {
        // 1. 灵动岛组件
        PickupWidgetLiveActivity()
        
        // 2. 控制中心组件 (iOS 18+)
        // 如果你的部署目标低于 iOS 18，可以用 #available 判断，但你是 iOS 26 所以不需要
        PickupWidgetControl()
    }
}
