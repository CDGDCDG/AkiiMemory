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
    var container: ModelContainer = {
        let schema = Schema([
            RecognizedItem.self,
            Expense.self,
            PartTimeJob.self
        ])
        
        let appGroupID = "group.com.cdg.akiimemory"
        let modelConfiguration: ModelConfiguration
        
        if let containerURL = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroupID) {
            let databaseURL = containerURL.appendingPathComponent("default.store")
            // ✅ 修复 1：ModelConfiguration 是结构体，直接通过参数初始化，不要写成函数调用
            modelConfiguration = ModelConfiguration(url: databaseURL, allowsSave: true)
            print("📂 数据库路径 (AppGroup): \(databaseURL.path)")
        } else {
            print("⚠️ 未找到 App Group，使用默认沙盒路径")
            modelConfiguration = ModelConfiguration(isStoredInMemoryOnly: false)
        }
        
        do {
            return try ModelContainer(for: schema, configurations: [modelConfiguration])
        } catch {
            fatalError("❌ 数据库初始化致命错误: \(error)")
        }
    }()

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
