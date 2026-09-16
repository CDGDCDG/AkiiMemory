//
//  NotificationManager.swift
//  Akii Memory
//
//  Created by DoGGle Chen on 2/11/26.
//


import Foundation
import UserNotifications

/// 通知管理器：现在仅保留「定时日程提醒」能力。
/// 原来的即时结果通知（扫描完成 / 导入完成 / 取件码 / 待办提醒）已由灵动岛 (LiveActivityManager) 取代。
class NotificationManager {

    /// 定时提醒：在未来某个时间触发 (用于日历日程的 30 分钟前提醒)
    static func scheduleReminder(title: String, body: String, at date: Date, identifier: String) {
        guard date > Date() else { return }

        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { granted, _ in
            guard granted else { return }

            let content = UNMutableNotificationContent()
            content.title = title
            content.body = body
            content.sound = .default

            let components = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: date)
            let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)

            let request = UNNotificationRequest(identifier: identifier, content: content, trigger: trigger)
            UNUserNotificationCenter.current().add(request) { error in
                if let error = error {
                    print("❌ 定时提醒添加失败: \(error)")
                }
            }
        }
    }

    /// 取消提醒
    static func cancelReminder(identifier: String) {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [identifier])
    }
}