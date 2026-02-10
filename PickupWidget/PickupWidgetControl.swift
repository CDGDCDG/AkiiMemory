//
//  PickupWidgetControl.swift
//  PickupWidget
//
//  Created by DoGGle Chen on 2/11/26.
//

import AppIntents
import SwiftUI
import WidgetKit

// MARK: - iOS 18 Control Widget
// 这是一个可以直接放在“控制中心”的按钮

struct PickupWidgetControl: ControlWidget {
    
    var body: some ControlWidgetConfiguration {
        // 定义一个静态配置 (不需要动态刷新)
        StaticControlConfiguration(
            kind: "com.cdg.Akii-Memory.PickupWidgetControl"
        ) {
            // 定义按钮行为
            ControlWidgetButton(action: ImportScreenshotIntent()) {
                Label("导入截图", systemImage: "plus.viewfinder")
            }
        }
        .displayName("导入截图")
        .description("快速识别最新截图并归档")
    }
}
