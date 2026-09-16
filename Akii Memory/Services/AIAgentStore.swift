//
//  AIAgentStore.swift
//  Akii Memory
//
//  Created by DoGGle Chen on 9/16/26.
//

import SwiftUI
import Combine
import Foundation

// MARK: - AI Agent 配置存储
/// 管理多个可切换的 AI 供应商配置档案。
/// 数据持久化在 App Group UserDefaults 中（JSON 字符串），
/// 主 App（设置页）与 AppIntent（Shortcut 导入）共用。
@MainActor
final class AIAgentStore: ObservableObject {

    static let shared = AIAgentStore()

    // UserDefaults 存储 Key
    private static let profilesKey = "AIAgentProfiles"
    private static let activeIDKey = "AIActiveProfileID"

    @Published private(set) var profiles: [AIAgentProfile] = []

    private init() {
        load()
    }

    // MARK: - 读取

    var activeProfile: AIAgentProfile? {
        profiles.first(where: { $0.isActive })
    }

    // MARK: - 增删改

    func add(_ profile: AIAgentProfile) {
        var new = profile
        // 第一个配置自动设为激活
        new.isActive = profiles.isEmpty || new.isActive
        profiles.append(new)
        save()
    }

    func update(_ profile: AIAgentProfile) {
        guard let index = profiles.firstIndex(where: { $0.id == profile.id }) else { return }
        profiles[index] = profile
        save()
    }

    func delete(_ profile: AIAgentProfile) {
        profiles.removeAll { $0.id == profile.id }

        // 删除激活项后，自动激活剩余第一个
        if !profiles.contains(where: { $0.isActive }), let first = profiles.first {
            makeActive(first)
        } else {
            save()
        }
    }

    /// 编辑保存：档案已存在则更新，否则新增。
    func addOrUpdate(_ profile: AIAgentProfile) {
        if let index = profiles.firstIndex(where: { $0.id == profile.id }) {
            profiles[index] = profile
        } else {
            var new = profile
            new.isActive = profiles.isEmpty || new.isActive
            profiles.append(new)
        }
        save()
    }

    func makeActive(_ profile: AIAgentProfile) {
        for i in profiles.indices {
            profiles[i].isActive = (profiles[i].id == profile.id)
        }
        save()
    }

    func clearAll() {
        profiles = []
        UserDefaults.shared.removeObject(forKey: Self.profilesKey)
        UserDefaults.shared.removeObject(forKey: Self.activeIDKey)
    }

    // MARK: - 持久化

    private func load() {
        let defaults = AppConstants.sharedDefaults

        if let data = defaults.data(forKey: Self.profilesKey),
           let decoded = try? JSONDecoder().decode([AIAgentProfile].self, from: data) {
            profiles = decoded
            return
        }

        // 兼容旧版单一配置：把老 key 迁移成一条档案
        if let migrated = Self.migrateLegacyConfig(defaults: defaults) {
            profiles = [migrated]
            save()
        }
    }

    private func save() {
        let defaults = AppConstants.sharedDefaults
        if let data = try? JSONEncoder().encode(profiles) {
            defaults.set(data, forKey: Self.profilesKey)
        }
        defaults.set(activeProfile?.id.uuidString, forKey: Self.activeIDKey)
    }

    // MARK: - 旧版数据迁移（一次性）

    nonisolated private static func migrateLegacyConfig(defaults: UserDefaults) -> AIAgentProfile? {
        let provider = defaults.string(forKey: AppConstants.Keys.aiProvider) ?? "custom"
        let customKey = defaults.string(forKey: AppConstants.Keys.aiAPIKey) ?? ""
        let customBaseURL = defaults.string(forKey: AppConstants.Keys.aiBaseURL) ?? AppConstants.defaultAIBaseURL
        let customModel = defaults.string(forKey: AppConstants.Keys.aiModel) ?? "doubao-seed-1-6-flash-250828"
        let geminiKey = defaults.string(forKey: "GeminiAPIKey") ?? ""
        let geminiModel = defaults.string(forKey: "GeminiModel") ?? "gemini-1.5-flash"

        if provider == "gemini", !geminiKey.isEmpty {
            return AIAgentProfile(name: "Gemini",
                                  provider: .gemini,
                                  apiKey: geminiKey,
                                  model: geminiModel,
                                  isActive: true)
        }
        if !customKey.isEmpty {
            return AIAgentProfile(name: "自定义",
                                  provider: .custom,
                                  baseURL: normalizeBaseURL(customBaseURL),
                                  apiKey: customKey,
                                  model: customModel,
                                  isActive: true)
        }
        return nil
    }

    nonisolated static func normalizeBaseURL(_ url: String) -> String {
        var trimmed = url.trimmingCharacters(in: .whitespacesAndNewlines)
        while trimmed.hasSuffix("/") { trimmed.removeLast() }
        return trimmed
    }

    // MARK: - AppIntent 直接读取（非 MainActor 环境）

    /// 供 AppIntent（Shortcut 导入）在非 SwiftUI 环境下读取当前激活配置。
    /// 直接解析 UserDefaults，不依赖 @MainActor 单例。
    nonisolated static func activeProfileFromDefaults() -> AIAgentProfile? {
        let defaults = AppConstants.sharedDefaults
        guard let data = defaults.data(forKey: profilesKey),
              let profiles = try? JSONDecoder().decode([AIAgentProfile].self, from: data) else {
            // 兼容旧版单一 key
            return migrateLegacyConfig(defaults: defaults)
        }
        return profiles.first { $0.isActive }
    }
}