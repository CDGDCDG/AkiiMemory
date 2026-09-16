//
//  AkiiMemoryWidgetBundle.swift
//  AkiiMemoryWidget
//
//  Created by DoGGle Chen on 9/16/26.
//

import WidgetKit
import SwiftUI

@main
struct AkiiMemoryWidgetBundle: WidgetBundle {
    var body: some Widget {
        // 灵动岛实时活动 (取件码 / 待办 / 导入结果)
        PickupLiveActivity()
    }
}