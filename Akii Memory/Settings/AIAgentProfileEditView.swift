//
//  AIAgentProfileEditView.swift
//  Akii Memory
//
//  Created by DoGGle Chen on 9/16/26.
//

import SwiftUI

// MARK: - AI Agent 配置编辑页（新增 / 修改档案）
struct AIAgentProfileEditView: View {
    @Environment(\.dismiss) private var dismiss

    let profileToEdit: AIAgentProfile?
    let onSave: (AIAgentProfile) -> Void

    // 表单状态
    @State private var name: String
    @State private var provider: AIAgentProfile.ProviderType
    @State private var baseURL: String
    @State private var apiKey: String
    @State private var model: String

    // 拉取模型 / 测试
    @State private var isFetchingModels = false
    @State private var availableModels: [String] = []
    @State private var isTesting = false
    @State private var testResult: Bool?

    private var isEditing: Bool { profileToEdit != nil }

    init(profileToEdit: AIAgentProfile?, onSave: @escaping (AIAgentProfile) -> Void) {
        self.profileToEdit = profileToEdit
        self.onSave = onSave
        _provider = State(initialValue: profileToEdit?.provider ?? .custom)
        _name = State(initialValue: profileToEdit?.name ?? "")
        _baseURL = State(initialValue: profileToEdit?.baseURL ?? AppConstants.defaultAIBaseURL)
        _apiKey = State(initialValue: profileToEdit?.apiKey ?? "")
        _model = State(initialValue: profileToEdit?.model ?? Self.defaultModel(for: profileToEdit?.provider ?? .custom))
    }

    var body: some View {
        NavigationStack {
            Form {
                Section(header: Text("基本信息")) {
                    TextField("配置名称（如：豆包、DeepSeek、Ollama）", text: $name)

                    Picker("供应商", selection: $provider) {
                        ForEach(AIAgentProfile.ProviderType.allCases) { type in
                            Text(type.displayName).tag(type)
                        }
                    }
                    .pickerStyle(.segmented)
                    .onChange(of: provider) { _, newValue in
                        // 供应商切换时重置模型为对应默认值
                        if !isEditing || model.isEmpty || availableModels.isEmpty {
                            model = Self.defaultModel(for: newValue)
                        }
                        availableModels = []
                        testResult = nil
                    }
                }

                if provider == .custom {
                    Section(header: Text("OpenAI 兼容接口"),
                            footer: Text("填好地址与 Key 后点「获取可用模型」自动拉取模型列表。")) {
                        VStack(alignment: .leading, spacing: 5) {
                            Text("API 地址 (Base URL)")
                                .font(.caption).foregroundStyle(.secondary)
                            TextField("https://ark.cn-beijing.volces.com/api/v3", text: $baseURL)
                                .textContentType(.URL)
                                .keyboardType(.URL)
                                .autocorrectionDisabled()
                                .textInputAutocapitalization(.never)
                                .onChange(of: baseURL) { _, newValue in
                                    baseURL = AIAgentStore.normalizeBaseURL(newValue)
                                }
                        }

                        VStack(alignment: .leading, spacing: 5) {
                            Text("API Key")
                                .font(.caption).foregroundStyle(.secondary)
                            SecureField("请输入 API Key", text: $apiKey)
                                .textContentType(.password)
                                .autocorrectionDisabled()
                                .textInputAutocapitalization(.never)
                        }

                        VStack(alignment: .leading, spacing: 5) {
                            Text("模型 (Model)")
                                .font(.caption).foregroundStyle(.secondary)

                            if !availableModels.isEmpty {
                                Menu {
                                    Picker("选择模型", selection: $model) {
                                        ForEach(availableModels, id: \.self) { m in
                                            Text(m).tag(m)
                                        }
                                    }
                                } label: {
                                    HStack {
                                        Text(model.isEmpty ? "点击选择模型" : model)
                                            .foregroundStyle(model.isEmpty ? .secondary : .primary)
                                            .lineLimit(1)
                                        Spacer()
                                        Image(systemName: "chevron.up.chevron.down")
                                            .font(.caption2).foregroundStyle(.tertiary)
                                    }
                                }
                            } else {
                                TextField("doubao-seed-1-6-flash-250828", text: $model)
                                    .autocorrectionDisabled()
                                    .textInputAutocapitalization(.never)
                            }
                        }

                        Button {
                            fetchModels()
                        } label: {
                            HStack {
                                if isFetchingModels {
                                    ProgressView()
                                    Text("获取中...")
                                } else {
                                    Label("获取可用模型", systemImage: "arrow.down.circle.dotted")
                                }
                                Spacer()
                                if !availableModels.isEmpty {
                                    Text("\(availableModels.count) 个可用")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                            }
                        }
                        .disabled(isFetchingModels || apiKey.isEmpty || baseURL.isEmpty)
                    }
                } else {
                    Section(header: Text("Google Gemini")) {
                        VStack(alignment: .leading, spacing: 5) {
                            Text("API Key")
                                .font(.caption).foregroundStyle(.secondary)
                            SecureField("请输入 Gemini API Key", text: $apiKey)
                                .textContentType(.password)
                                .autocorrectionDisabled()
                                .textInputAutocapitalization(.never)
                        }
                        VStack(alignment: .leading, spacing: 5) {
                            Text("Model")
                                .font(.caption).foregroundStyle(.secondary)
                            TextField("gemini-1.5-flash", text: $model)
                                .autocorrectionDisabled()
                                .textInputAutocapitalization(.never)
                        }
                    }
                }

                Section {
                    Button {
                        testConnection()
                    } label: {
                        HStack {
                            Text(isTesting ? "测试中..." : "测试连通性")
                            Spacer()
                            if let result = testResult {
                                Image(systemName: result ? "checkmark.circle.fill" : "xmark.circle.fill")
                                    .foregroundStyle(result ? .green : .red)
                            }
                        }
                    }
                    .disabled(isTesting || apiKey.isEmpty || (provider == .custom && model.isEmpty))

                    Button {
                        save()
                    } label: {
                        HStack {
                            Spacer()
                            Text(isEditing ? "保存修改" : "保存配置")
                                .font(.headline)
                            Spacer()
                        }
                    }
                    .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || apiKey.isEmpty)
                }
            }
            .navigationTitle(isEditing ? "编辑 AI 配置" : "新增 AI 配置")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
            }
        }
    }

    // MARK: - 逻辑

    private func save() {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let config = AIAgentProfile(
            id: profileToEdit?.id ?? UUID(),
            name: trimmedName,
            provider: provider,
            baseURL: provider == .custom ? AIAgentStore.normalizeBaseURL(baseURL) : "",
            apiKey: apiKey.trimmingCharacters(in: .whitespacesAndNewlines),
            model: model.trimmingCharacters(in: .whitespacesAndNewlines),
            isActive: profileToEdit?.isActive ?? false
        )
        onSave(config)
        dismiss()
    }

    private func fetchModels() {
        isFetchingModels = true
        availableModels = []
        Task {
            do {
                let models = try await VolcengineService.fetchModels(
                    baseURL: AIAgentStore.normalizeBaseURL(baseURL),
                    apiKey: apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
                )
                await MainActor.run {
                    availableModels = models
                    isFetchingModels = false
                    if !models.isEmpty && !models.contains(model) {
                        model = models[0]
                    }
                }
            } catch {
                print("Fetch models failed: \(error)")
                await MainActor.run {
                    isFetchingModels = false
                }
            }
        }
    }

    private func testConnection() {
        isTesting = true
        testResult = nil
        Task {
            do {
                let success: Bool
                switch provider {
                case .custom:
                    success = try await VolcengineService.testConnection(
                        baseURL: AIAgentStore.normalizeBaseURL(baseURL),
                        apiKey: apiKey.trimmingCharacters(in: .whitespacesAndNewlines),
                        model: model.trimmingCharacters(in: .whitespacesAndNewlines)
                    )
                case .gemini:
                    success = try await GeminiService.testConnection(
                        apiKey: apiKey.trimmingCharacters(in: .whitespacesAndNewlines),
                        model: model.trimmingCharacters(in: .whitespacesAndNewlines)
                    )
                }
                await MainActor.run {
                    testResult = success
                    isTesting = false
                }
            } catch {
                print("AI test failed: \(error)")
                await MainActor.run {
                    testResult = false
                    isTesting = false
                }
            }
        }
    }

    private static func defaultModel(for provider: AIAgentProfile.ProviderType) -> String {
        switch provider {
        case .custom: return "doubao-seed-1-6-flash-250828"
        case .gemini: return "gemini-1.5-flash"
        }
    }
}

#Preview {
    AIAgentProfileEditView(profileToEdit: nil) { _ in }
}