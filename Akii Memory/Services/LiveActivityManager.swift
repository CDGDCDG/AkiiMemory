//
//  LiveActivityManager.swift
//  Akii Memory
//
//  Created by DoGGle Chen on 9/16/26.
//


import ActivityKit
import UIKit

/// 灵动岛管理器：取代原有的本地通知反馈。
/// 识别到取件码 / 待办 / 扫描导入完成时，在灵动岛显示 30 秒后自动消失。
@MainActor
final class LiveActivityManager {

    static let shared = LiveActivityManager()

    /// 灵动岛显示时长（秒），显示完自动消失
    private let displaySeconds: TimeInterval = 30

    // 常驻显示的餐饮取餐码（保留显示，直到用户点击「已完成」或主动结束）
    private(set) var isFoodPickupShowing = false

    /// 当前正在显示的实时活动（同一时间只保留一个，新的会顶掉旧的）
    private var currentActivity: Activity<PickupAttributes>?

    private init() {}

    // MARK: - 统一入口

    /// 在灵动岛显示一条消息，`displaySeconds` 秒后自动结束消失。
    /// - Parameters:
    ///   - symbol: SF Symbol 名称
    ///   - kind: 类别（取件码 / 待办 / 导入完成）
    ///   - code: 主标题
    ///   - detail: 副标题
    ///   - status: 状态描述
    func show(symbol: String, kind: String, code: String, detail: String, status: String, persistent: Bool = false) {
        // 顶掉上一条，避免灵动岛堆积
        endCurrent()
        isFoodPickupShowing = persistent

        // 灵动岛是否可用（真机 iPhone 14 Pro 及以上；不支持时静默跳过）
        guard ActivityAuthorizationInfo().areActivitiesEnabled else { return }

        let attributes = PickupAttributes(
            code: code,
            stationName: detail,
            typeName: kind,
            symbolName: symbol,
            persistent: persistent
        )
        let contentState = PickupAttributes.ContentState(status: status)

        let seconds = displaySeconds

        do {
            let activity = try Activity<PickupAttributes>.request(
                attributes: attributes,
                content: ActivityContent(state: contentState, staleDate: nil),
                pushType: nil
            )
            currentActivity = activity

            // 常驻模式（餐饮取餐码）：保留显示，不自动消失。
            // 非持续消息：30 秒后自动结束消失。
            if !persistent {
                Task.detached {
                    try? await Task.sleep(nanoseconds: UInt64(seconds) * 1_000_000_000)
                    guard !Task.isCancelled else { return }
                    await activity.end(nil, dismissalPolicy: .immediate)
                }
            }
        } catch {
            print("❌ 灵动岛启动失败: \(error)")
        }
    }

    // MARK: - 快捷方法

    /// 展示取件码（取代原来的本地通知提醒）
    func showPickup(code: String, station: String = "请尽快取件") {
        show(
            symbol: "shippingbox.fill",
            kind: "取件码",
            code: code,
            detail: station.count > 16 ? String(station.prefix(16)) : station,
            status: "请取出你的包裹"
        )
    }

    /// 展示餐饮取餐码（常驻显示，直到用户点击「已完成」或主动结束）
    func showFoodPickup(code: String, station: String = "请到店取餐") {
        show(
            symbol: "takeoutbag.and.cup.and.straw.fill",
            kind: "取餐码",
            code: code,
            detail: station.count > 16 ? String(station.prefix(16)) : station,
            status: "出示取餐码取餐",
            persistent: true
        )
    }

    /// 判断一段文本是否为餐饮取餐码（vs 快递取件码）
    /// 命中餐饮/奶茶/咖啡/外卖/取餐等关键词即为餐饮取餐码，走常驻显示。
    static func isFoodPickupText(_ text: String) -> Bool {
        let keywords = ["取餐", "取餐码", "奶茶", "咖啡", "外卖", "茶饮", "饮品", "餐饮", "点餐", "订餐"]
        return keywords.contains { text.contains($0) }
    }

    /// 展示待办提醒（取代原来的本地通知提醒）
    func showTodo(text: String) {
        let short = text.components(separatedBy: .newlines).first?.trimmingCharacters(in: .whitespacesAndNewlines) ?? "待办事项"
        let title = short.count > 16 ? String(short.prefix(16)) + "..." : short
        show(
            symbol: "checklist",
            kind: "待办",
            code: title,
            detail: "已保存到 Akii Memo",
            status: "不要忘啦"
        )
    }

    /// 展示扫描完成结果（取代扫描完成的本地通知）
    func showScanDone(count: Int) {
        show(
            symbol: "doc.viewfinder",
            kind: "扫描完成",
            code: "已生成 \(count) 条记忆",
            detail: "已自动识别并保存",
            status: "可在 Akii Memo 查看"
        )
    }

    /// 展示照片导入结果（取代导入完成的本地通知）
    func showImportDone(count: Int) {
        show(
            symbol: "checkmark.circle.fill",
            kind: "导入完成",
            code: "已导入 \(count) 条内容",
            detail: "已自动识别并分类",
            status: "可在列表查看"
        )
    }

    // MARK: - 结束

    /// 结束当前的灵动岛显示
    func endCurrent() {
        isFoodPickupShowing = false
        guard let activity = currentActivity else { return }
        Task {
            await activity.end(nil, dismissalPolicy: .immediate)
            currentActivity = nil
        }
    }

    /// 结束所有常驻的餐饮取餐码实时活动（由「已完成」按钮触发，
    /// 遍历全部以防跨进程遗漏）。@MainActor 隔离，供 AppIntent 调用。
    func endAllFoodPickups() async {
        isFoodPickupShowing = false
        let activities = Activity<PickupAttributes>.activities
        for activity in activities {
            await activity.end(nil, dismissalPolicy: .immediate)
        }
    }
}