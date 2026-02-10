//
//  NotificationManager.swift
//  Akii Memory
//
//  Created by DoGGle Chen on 2/11/26.
//


import Foundation
import UserNotifications

class NotificationManager {
    /// 发送本地通知
    /// - Parameters:
    ///   - title: 标题 (如: 记账成功)
    ///   - body: 内容 (如: 识别到餐饮支出 ¥24.0)
    static func sendNotification(title: String, body: String) {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default

        // 1秒后触发
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 0.5, repeats: false)
        
        let request = UNNotificationRequest(
            identifier: UUID().uuidString,
            content: content,
            trigger: trigger
        )

        UNUserNotificationCenter.current().add(request) { error in
            if let error = error {
                print("❌ 发送通知失败: \(error)")
            }
        }
    }
}
