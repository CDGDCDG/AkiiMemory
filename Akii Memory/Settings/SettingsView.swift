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
    static let shared = AppConstants.sharedDefaults
}

struct SettingsView: View {
    @Environment(\.modelContext) private var modelContext
    @ObservedObject private var syncManager = SyncManager.shared
    @StateObject private var aiStore = AIAgentStore.shared

    // MARK: - 持久化存储 (共享存储)
    @AppStorage("NutstoreUser", store: .shared) private var username = ""
    @AppStorage("NutstorePass", store: .shared) private var password = ""

    // MARK: - 状态管理
    @State private var editingProfile: AIAgentProfile?
    @State private var showNewProfileEditor = false
    @State private var profileDetail: AIAgentProfile?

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
                
                /// MARK: - 2. AI Agent 配置（多档案）
                Section(
                    header: Text("AI Agent"),
                    footer: Text("可保存多个供应商配置（豆包 Ark、DeepSeek、Ollama、Gemini 等）并随时切换。点「编辑」修改档案，点星标设为当前使用。")
                ) {
                    if aiStore.profiles.isEmpty {
                        HStack {
                            Spacer()
                            Text("暂无配置，点击下方新增")
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                            Spacer()
                        }
                        .padding(.vertical, 8)
                    } else {
                        ForEach(aiStore.profiles) { profile in
                            Button {
                                profileDetail = profile
                            } label: {
                                HStack(spacing: 12) {
                                    // 星标切换键
                                    Image(systemName: profile.isActive ? "star.fill" : "star")
                                        .foregroundStyle(profile.isActive ? .yellow : .secondary)
                                        .contentShape(Rectangle())
                                        .onTapGesture {
                                            aiStore.makeActive(profile)
                                        }
                                        .padding(.vertical, 4)

                                    VStack(alignment: .leading, spacing: 3) {
                                        Text(profile.name)
                                            .font(.subheadline.weight(.semibold))
                                            .foregroundStyle(.primary)
                                        Text(profile.provider.displayName + " · " + (profile.model.isEmpty ? "未选模型" : profile.model))
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                            .lineLimit(1)
                                    }
                                    Spacer()
                                    if profile.isActive {
                                        Text("当前")
                                            .font(.caption2.bold())
                                            .padding(.horizontal, 6)
                                            .padding(.vertical, 3)
                                            .background(Color.blue.opacity(0.12))
                                            .foregroundStyle(.blue)
                                            .cornerRadius(5)
                                    } else {
                                        Image(systemName: "chevron.right")
                                            .font(.caption2)
                                            .foregroundStyle(.tertiary)
                                    }
                                }
                            }
                            .buttonStyle(.plain)
                            .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                                Button(role: .destructive) {
                                    aiStore.delete(profile)
                                } label: {
                                    Label("删除", systemImage: "trash")
                                }
                                Button {
                                    editingProfile = profile
                                } label: {
                                    Label("编辑", systemImage: "pencil")
                                }
                                .tint(.blue)
                            }
                        }
                    }

                    Button {
                        showNewProfileEditor = true
                    } label: {
                        Label("新增 AI 配置", systemImage: "plus.circle")
                    }
                }
                .sheet(item: $profileDetail) { profile in
                    AIAgentDetailView(
                        profile: profile,
                        onEdit: { editingProfile = profile },
                        onActivate: { aiStore.makeActive(profile) },
                        onDelete: {
                            aiStore.delete(profile)
                            profileDetail = nil
                        }
                    )
                }
                .sheet(item: $editingProfile) { profile in
                    AIAgentProfileEditView(profileToEdit: profile) { saved in
                        aiStore.addOrUpdate(saved)
                    }
                }
                .sheet(isPresented: $showNewProfileEditor) {
                    AIAgentProfileEditView(profileToEdit: nil) { saved in
                        aiStore.add(saved)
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
    
    private func normalizeBaseURL(_ url: String) -> String {
        AIAgentStore.normalizeBaseURL(url)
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
