//
//  AppConstants.swift
//  Akii Memory
//
//  Created by DoGGle Chen on 9/16/26.
//

import Foundation

/// 全局 App 配置常量
enum AppConstants {

    /// App Group 标识（需与 Entitlements 中完全一致，区分大小写）
    static let appGroupID = "group.com.cdg.AkiiMemory"

    /// 应用内共享的 UserDefaults（用于设置持久化、Intent 扩展读取）
    static let sharedDefaults: UserDefaults = {
        guard let defaults = UserDefaults(suiteName: appGroupID) else {
            return .standard
        }
        return defaults
    }()

    /// AI 自定义接口默认地址（火山引擎豆包 Ark 兼容 OpenAI 协议）
    static let defaultAIBaseURL = "https://ark.cn-beijing.volces.com/api/v3"

    /// 各数据模块存储 Key
    enum Keys {
        static let aiProvider = "AIProvider"
        static let aiBaseURL = "AIAPIBaseURL"
        static let aiAPIKey = "AICustomAPIKey"
        static let aiModel = "AIModel"

        static let nutstoreUser = "NutstoreUser"
        static let nutstorePass = "NutstorePass"

        static let lastSyncTime = "LastSyncTime"
    }
}