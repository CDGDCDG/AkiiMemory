//
//  PickupLiveActivity.swift
//  AkiiMemoryWidget
//
//  Created by DoGGle Chen on 9/16/26.
//


import WidgetKit
import SwiftUI
import ActivityKit
import AppIntents

// MARK: - 灵动岛 / 实时活动 (Live Activity)
// 用于取代本地通知：识别到取件码、待办、扫描/导入完成时，
// 在灵动岛显示 30 秒后由主 App 自动结束消失。

struct PickupLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: PickupAttributes.self) { context in
            // ----------------- 锁屏 / 展开时的渲染 -----------------
            PickupActivityLockScreenView(context: context)
                .activityBackgroundTint(.black.opacity(0.75))
                .activitySystemActionForegroundColor(.white)

        } dynamicIsland: { context in
            DynamicIsland {
                // 展开状态（长按 / 点击放大时显示）
                DynamicIslandExpandedRegion(.leading) {
                    Image(systemName: context.attributes.symbolName)
                        .font(.title2)
                        .foregroundStyle(.tint)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    Text(context.attributes.typeName)
                        .font(.caption.bold())
                        .foregroundStyle(.secondary)
                }
                DynamicIslandExpandedRegion(.center) {
                    VStack(spacing: 2) {
                        Text(context.attributes.code)
                            .font(.headline)
                            .lineLimit(1)
                        Text(context.attributes.stationName)
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                }
                DynamicIslandExpandedRegion(.bottom) {
                    if context.attributes.persistent {
                        // 餐饮取餐码常驻显示：提供「已完成」按钮供用户手动关闭
                        HStack {
                            Text(context.state.status)
                                .font(.caption)
                                .foregroundStyle(.white.opacity(0.9))
                                .lineLimit(1)
                            Spacer()
                            Button(intent: CompletePickupIntent()) {
                                Label("已完成", systemImage: "checkmark.circle.fill")
                                    .font(.caption.bold())
                            }
                            .buttonBorderShape(.capsule)
                        }
                    } else {
                        HStack {
                            Text(context.state.status)
                                .font(.caption)
                                .foregroundStyle(.white.opacity(0.9))
                                .lineLimit(1)
                            Spacer()
                        }
                    }
                }
            } compactLeading: {
                // 紧凑（收起）状态左侧
                Image(systemName: context.attributes.symbolName)
                    .foregroundStyle(.tint)
                    .padding(.leading, 2)
            } compactTrailing: {
                // 紧凑（收起）状态右侧
                Text(context.attributes.code)
                    .font(.caption.bold())
                    .lineLimit(1)
            } minimal: {
                Image(systemName: context.attributes.symbolName)
                    .foregroundStyle(.tint)
            }
        }
        .configurationDisplayName("Akii 灵动岛")
        .description("自动在灵动岛显示取件码、待办与导入结果")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

// MARK: - 锁屏视图
struct PickupActivityLockScreenView: View {
    let context: ActivityViewContext<PickupAttributes>

    var body: some View {
        HStack(spacing: 12) {
            // 左侧图标
            ZStack {
                Circle()
                    .fill(Color.blue.opacity(0.18))
                    .frame(width: 44, height: 44)
                Image(systemName: context.attributes.symbolName)
                    .font(.title3)
                    .foregroundStyle(.tint)
            }

            // 中间文字
            VStack(alignment: .leading, spacing: 3) {
                Text(context.attributes.code)
                    .font(.headline)
                    .lineLimit(1)
                Text(context.attributes.stationName)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            // 右侧状态
            VStack(alignment: .trailing, spacing: 2) {
                Text(context.attributes.typeName)
                    .font(.caption2.bold())
                    .foregroundStyle(.secondary)
                Text(context.state.status)
                    .font(.caption)
                    .foregroundStyle(.primary)
                    .lineLimit(1)
            }
        }
        .padding()

        // 餐饮取餐码常驻显示：锁屏上也提供「已完成」按钮
        if context.attributes.persistent {
            Button(intent: CompletePickupIntent()) {
                Label("已完成", systemImage: "checkmark.circle.fill")
                    .font(.footnote.bold())
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .buttonBorderShape(.capsule)
            .tint(.green)
            .padding(.horizontal)
            .padding(.bottom)
        }
    }
}

// MARK: - 占位/预览
#Preview("通知样式", as: .content, using: PickupAttributes.preview) {
    PickupLiveActivity()
} contentStates: {
    PickupAttributes.ContentState.preview
}