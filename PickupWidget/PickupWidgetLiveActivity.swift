//
//  PickupWidgetLiveActivity.swift
//  PickupWidget
//
//  Created by DoGGle Chen on 2/11/26.
//

import ActivityKit
import WidgetKit
import SwiftUI

struct PickupWidgetLiveActivity: Widget {
    
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: PickupAttributes.self) { context in
            // MARK: - 锁屏/通知中心界面 (Lock Screen / Banner)
            // 这里显示在锁屏上或者还没解锁时的通知区域
            HStack(spacing: 12) {
                // 左侧图标
                ZStack {
                    Circle().fill(Color.blue.opacity(0.2))
                    Image(systemName: context.attributes.typeName == "快递" ? "shippingbox.fill" : "cup.and.saucer.fill")
                        .foregroundStyle(.blue)
                }
                .frame(width: 40, height: 40)
                
                VStack(alignment: .leading, spacing: 2) {
                    // ✅ 动态读取站点名称
                    Text(context.attributes.stationName)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    
                    // ✅ 动态读取取件码
                    Text("取件码: \(context.attributes.code)")
                        .font(.title3)
                        .bold()
                        .foregroundStyle(.primary)
                }
                
                Spacer()
                
                // 右侧状态 (来自 ContentState)
                Text(context.state.status)
                    .font(.caption)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color.secondary.opacity(0.2))
                    .clipShape(Capsule())
            }
            .padding()
            
        } dynamicIsland: { context in
            // MARK: - 灵动岛界面 (Dynamic Island)
            DynamicIsland {
                // 🟢 展开模式 (长按灵动岛时)
                DynamicIslandExpandedRegion(.leading) {
                    Label(context.attributes.typeName, systemImage: context.attributes.typeName == "快递" ? "shippingbox" : "cup.and.saucer")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                
                DynamicIslandExpandedRegion(.trailing) {
                    Text(context.state.status)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                
                DynamicIslandExpandedRegion(.center) {
                    VStack(alignment: .center) {
                        Text(context.attributes.stationName)
                            .font(.headline)
                        
                        Text(context.attributes.code)
                            .font(.system(size: 40, weight: .heavy, design: .rounded))
                            .foregroundStyle(.blue)
                    }
                }
                
                DynamicIslandExpandedRegion(.bottom) {
                    // 底部可以放操作按钮，比如“复制”
                    Button {
                        // 这里的 Action 需要通过 AppIntent 触发，暂时留空或仅作展示
                    } label: {
                        Label("前往 App 查看详情", systemImage: "arrow.up.right")
                            .font(.caption2)
                    }
                    .buttonStyle(.bordered)
                    .tint(.blue)
                }
                
            } compactLeading: {
                // 🔴 收起模式 - 左侧 (显示图标)
                HStack {
                    Image(systemName: context.attributes.typeName == "快递" ? "shippingbox.fill" : "cup.and.saucer.fill")
                        .foregroundStyle(.blue)
                    Text(context.attributes.stationName)
                        .font(.caption2)
                        .lineLimit(1)
                }
            } compactTrailing: {
                // 🔴 收起模式 - 右侧 (显示取件码)
                Text(context.attributes.code)
                    .font(.caption)
                    .bold()
                    .foregroundStyle(.blue)
            } minimal: {
                // 🟡 最小模式 (当有多个灵动岛活动时)
                Image(systemName: "shippingbox.fill")
                    .foregroundStyle(.blue)
            }
        }
    }
}
