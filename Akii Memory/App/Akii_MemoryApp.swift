//
//  SnapMindApp.swift
//  Akii Memory
//
//  Created by DoGGle Chen on 2/11/26.
//


import SwiftUI
import SwiftData
import UserNotifications
import Combine // ✅ 修复 2：必须导入 Combine 才能使用 ObservableObject

@main
struct Akii_MemoryApp: App {
    
    // ✅ 声明通知代理对象
    @StateObject private var notificationDelegate = NotificationDelegate()
    
    // MARK: - 数据库容器配置
    // ✅ 全局唯一容器：与 AppIntent（Shortcut 导入）共用同一 App Group 存储
    var container: ModelContainer = sharedModelContainer

    // MARK: - 初始化
    init() {
        requestNotificationPermission()
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .onAppear {
                    // ✅ 将代理绑定到通知中心
                    UNUserNotificationCenter.current().delegate = notificationDelegate
                }
        }
        .modelContainer(container)
    }
    
    // MARK: - 私有方法
    private func requestNotificationPermission() {
        let center = UNUserNotificationCenter.current()
        center.requestAuthorization(options: [.alert, .sound, .badge]) { granted, error in
            if granted {
                print("✅ 已获得推送通知权限")
            } else if let error = error {
                print("❌ 通知权限请求失败: \(error.localizedDescription)")
            }
        }
    }
}

// MARK: - 通知代理类
// ✅ 修复 2：确保导入了 Combine 库，否则此处会提示不符合 ObservableObject
class NotificationDelegate: NSObject, UNUserNotificationCenterDelegate, ObservableObject {
    
    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                willPresent notification: UNNotification,
                                withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        // 让通知在 App 处于前台时也能弹出横幅和声音
        completionHandler([.banner, .list, .sound])
    }
    
    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                didReceive response: UNNotificationResponse,
                                withCompletionHandler completionHandler: @escaping () -> Void) {
        print("💡 用户点击了通知: \(response.notification.request.content.body)")
        completionHandler()
    }
}
