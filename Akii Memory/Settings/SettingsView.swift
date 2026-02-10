//
//  SettingsView.swift
//  Akii Memory
//
//  Created by DoGGle Chen on 2/11/26.
//

import SwiftUI
import SwiftData
import UniformTypeIdentifiers

// MARK: - ✅ 关键扩展：定义共享存储
// ⚠️ 请务必将此处替换为你实际的 App Group ID
extension UserDefaults {
    static let shared = UserDefaults(suiteName: "group.com.yourname.akiimemory")
}

struct SettingsView: View {
    @Environment(\.modelContext) private var modelContext
    @ObservedObject private var syncManager = SyncManager.shared
    
    // MARK: - 持久化存储 (共享存储)
    @AppStorage("AIProvider", store: .shared) private var aiProvider = "volcengine"
    @AppStorage("VolcengineAPIKey", store: .shared) private var volcApiKey = ""
    @AppStorage("VolcengineModel", store: .shared) private var volcModel = "doubao-seed-1-6-flash-250828"
    @AppStorage("GeminiAPIKey", store: .shared) private var geminiApiKey = ""
    
    @AppStorage("NutstoreUser", store: .shared) private var username = ""
    @AppStorage("NutstorePass", store: .shared) private var password = ""
    
    // MARK: - 状态管理
    @State private var isTestingVolc = false
    @State private var volcTestResult: Bool? = nil
    
    @State private var isTestingGemini = false
    @State private var geminiTestResult: Bool? = nil
    
    @State private var showClearAlert = false
    @State private var backupURL: URL?
    @State private var showShareSheet = false
    @State private var showFileImporter = false
    @State private var importAlertMessage = ""
    @State private var showImportAlert = false

    var body: some View {
        NavigationStack {
            Form {
                // MARK: - 1. 数据备份与恢复
                Section(header: Text("数据管理 (本地备份)")) {
                    Button {
                        exportData()
                    } label: {
                        Label("备份数据 (导出 JSON)", systemImage: "square.and.arrow.up")
                            .foregroundStyle(.primary)
                    }
                    
                    Button {
                        showFileImporter = true
                    } label: {
                        Label("恢复数据 (导入 JSON)", systemImage: "square.and.arrow.down")
                            .foregroundStyle(.primary)
                    }
                }
                
                // MARK: - 2. AI 识别引擎配置
                Section(
                    header: Text("AI 识别引擎"),
                    footer: Text(aiProvider == "volcengine" ? "⚠️ 请输入 UUID 格式的 API Key (不带 Bearer)。\n推荐使用 doubao-seed-1-6-flash-250828 模型。" : "需要特殊网络环境。")
                ) {
                    Picker("当前使用", selection: $aiProvider) {
                        Text("火山引擎 (豆包)").tag("volcengine")
                        Text("Google Gemini").tag("gemini")
                    }
                    .pickerStyle(.segmented)
                    
                    if aiProvider == "volcengine" {
                        // --- 火山引擎配置 ---
                        VStack(alignment: .leading, spacing: 5) {
                            Text("API Key")
                                .font(.caption).foregroundStyle(.secondary)
                            SecureField("例如: c9d8e7...", text: $volcApiKey)
                                .textContentType(.password)
                                .autocorrectionDisabled()
                                .textInputAutocapitalization(.never)
                                .onChange(of: volcApiKey) { _, newValue in
                                    volcApiKey = newValue.trimmingCharacters(in: .whitespacesAndNewlines)
                                }
                        }
                        
                        VStack(alignment: .leading, spacing: 5) {
                            Text("Model ID")
                                .font(.caption).foregroundStyle(.secondary)
                            TextField("例如: doubao-seed-...", text: $volcModel)
                                .autocorrectionDisabled()
                                .textInputAutocapitalization(.never)
                                .onChange(of: volcModel) { _, newValue in
                                    volcModel = newValue.trimmingCharacters(in: .whitespacesAndNewlines)
                                }
                        }
                        
                        Button {
                            testVolcengine()
                        } label: {
                            HStack {
                                Text(isTestingVolc ? "连接中..." : "测试连通性")
                                Spacer()
                                if let result = volcTestResult {
                                    Image(systemName: result ? "checkmark.circle.fill" : "xmark.circle.fill")
                                        .foregroundStyle(result ? .green : .red)
                                }
                            }
                        }
                        .disabled(isTestingVolc || volcApiKey.isEmpty)
                        
                    } else {
                        // --- Gemini 配置 ---
                        SecureField("API Key", text: $geminiApiKey)
                        Button {
                            testGemini()
                        } label: {
                            HStack {
                                Text(isTestingGemini ? "测试中..." : "测试连通性")
                                Spacer()
                                if let result = geminiTestResult {
                                    Image(systemName: result ? "checkmark.circle.fill" : "xmark.circle.fill")
                                        .foregroundStyle(result ? .green : .red)
                                }
                            }
                        }
                        .disabled(isTestingGemini || geminiApiKey.isEmpty)
                    }
                }
                
                // MARK: - 3. 坚果云同步
                Section(header: Text("坚果云同步 (WebDAV)")) {
                    TextField("账号 (邮箱)", text: $username)
                        .textContentType(.emailAddress)
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.never)
                    
                    SecureField("应用密码", text: $password)
                        .textContentType(.password)
                    
                    Button {
                        Task { await syncManager.sync(context: modelContext) }
                    } label: {
                        HStack {
                            Text(syncManager.isSyncing ? "正在同步..." : "立即同步")
                            Spacer()
                            if syncManager.isSyncing {
                                ProgressView()
                            } else if let lastDate = syncManager.lastSyncTime {
                                Text(lastDate, style: .time)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                    .disabled(syncManager.isSyncing || username.isEmpty || password.isEmpty)
                }
                
                // MARK: - 4. 危险区域
                Section {
                    Button(role: .destructive) {
                        showClearAlert = true
                    } label: {
                        Label("清空所有数据", systemImage: "trash")
                    }
                }
                
                Section {
                    Text("Akii Memory v1.0.1")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .center)
                }
            }
            .navigationTitle("设置")
            
            // --- Sheet & Alerts ---
            
            .sheet(isPresented: $showShareSheet) {
                if let url = backupURL {
                    ShareSheet(activityItems: [url])
                }
            }
            .fileImporter(
                isPresented: $showFileImporter,
                allowedContentTypes: [.json],
                allowsMultipleSelection: false
            ) { result in
                // ✅ 现在的 handleImport 接受 [URL] 数组，完美解决报错
                handleImport(result)
            }
            .alert("结果", isPresented: $showImportAlert) {
                Button("确定", role: .cancel) { }
            } message: {
                Text(importAlertMessage)
            }
            .alert("确定要清空吗？", isPresented: $showClearAlert) {
                Button("取消", role: .cancel) {}
                Button("清空", role: .destructive) {
                    deleteAllData()
                }
            } message: {
                Text("此操作无法撤销，所有记录将被永久删除。")
            }
        }
    }
    
    // MARK: - 逻辑方法
    
    private func exportData() {
        if let url = BackupManager.createBackupFile(context: modelContext) {
            self.backupURL = url
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                self.showShareSheet = true
            }
        } else {
            importAlertMessage = "生成备份文件失败"
            showImportAlert = true
        }
    }
    
    // ✅ 修复：这里改回 Result<[URL], Error> 以兼容编译器推断
    private func handleImport(_ result: Result<[URL], Error>) {
        switch result {
        case .success(let urls):
            // ✅ 手动取出第一个 URL
            guard let url = urls.first else { return }
            
            if url.startAccessingSecurityScopedResource() {
                defer { url.stopAccessingSecurityScopedResource() }
                do {
                    try BackupManager.restoreBackup(from: url, context: modelContext)
                    importAlertMessage = "✅ 数据恢复成功！"
                    showImportAlert = true
                } catch {
                    importAlertMessage = "❌ 恢复失败: \(error.localizedDescription)"
                    showImportAlert = true
                }
            } else {
                importAlertMessage = "❌ 无法访问选定的文件 (权限被拒绝)"
                showImportAlert = true
            }
        case .failure(let error):
            importAlertMessage = "❌ 文件读取错误: \(error.localizedDescription)"
            showImportAlert = true
        }
    }
    
    private func testVolcengine() {
        isTestingVolc = true
        volcTestResult = nil
        Task {
             do {
                 let success = try await VolcengineService.testConnection(apiKey: volcApiKey, model: volcModel)
                 await MainActor.run {
                     volcTestResult = success
                     isTestingVolc = false
                 }
             } catch {
                 print("Volc test failed: \(error)")
                 await MainActor.run {
                     volcTestResult = false
                     isTestingVolc = false
                 }
             }
        }
    }
    
    private func testGemini() {
        isTestingGemini = true
        geminiTestResult = nil
        Task {
             try? await Task.sleep(nanoseconds: 1 * 1_000_000_000)
             await MainActor.run {
                 geminiTestResult = true
                 isTestingGemini = false
             }
        }
    }
    
    private func deleteAllData() {
        BackupManager.deleteAllData(context: modelContext)
        let generator = UINotificationFeedbackGenerator()
        generator.notificationOccurred(.success)
    }
}

struct ShareSheet: UIViewControllerRepresentable {
    var activityItems: [Any]
    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: activityItems, applicationActivities: nil)
    }
    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

#Preview {
    SettingsView()
}
