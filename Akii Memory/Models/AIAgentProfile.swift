//
//  AIAgentProfile.swift
//  Akii Memory
//
//  Created by DoGGle Chen on 9/16/26.
//

import Foundation

// MARK: - AI Agent 配置档案
/// 一个可保存、可切换使用的供应商配置。
/// - 序列化后存入 App Group UserDefaults，供主 App 与 AppIntent 共同读取。
struct AIAgentProfile: Codable, Identifiable, Equatable, Hashable {

    // 供应商类型（决定调用哪个服务）
    enum ProviderType: String, Codable, CaseIterable, Identifiable {
        case custom   // OpenAI 兼容协议（豆包/DeepSeek/Ollama 等）
        case gemini   // Google Gemini

        var id: String { rawValue }

        var displayName: String {
            switch self {
            case .custom: return "自定义 (OpenAI 兼容)"
            case .gemini: return "Google Gemini"
            }
        }
    }

    var id: UUID
    var name: String
    var provider: ProviderType

    // custom: OpenAI 兼容 Base URL；gemini 时为空
    var baseURL: String
    var apiKey: String
    var model: String

    /// 是否为「默认/选中」配置（持久化字段，便于 AppIntent 读取时直接判断）
    var isActive: Bool

    init(
        id: UUID = UUID(),
        name: String,
        provider: ProviderType,
        baseURL: String = "",
        apiKey: String = "",
        model: String = "",
        isActive: Bool = false
    ) {
        self.id = id
        self.name = name
        self.provider = provider
        self.baseURL = baseURL
        self.apiKey = apiKey
        self.model = model
        self.isActive = isActive
    }
}