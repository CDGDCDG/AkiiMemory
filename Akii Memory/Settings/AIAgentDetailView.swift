//
//  AIAgentDetailView.swift
//  Akii Memory
//
//  Created by DoGGle Chen on 9/16/26.
//

import SwiftUI

// MARK: - AI Agent 档案详情
struct AIAgentDetailView: View {
    @Environment(\.dismiss) private var dismiss

    let profile: AIAgentProfile
    let onEdit: () -> Void
    let onActivate: () -> Void
    let onDelete: () -> Void

    @State private var showDeleteConfirm = false

    var body: some View {
        NavigationStack {
            List {
                Section {
                    HStack {
                        Text("名称")
                        Spacer()
                        Text(profile.name)
                            .foregroundStyle(.secondary)
                    }
                    HStack {
                        Text("供应商")
                        Spacer()
                        Text(profile.provider.displayName)
                            .foregroundStyle(.secondary)
                    }
                    if profile.provider == .custom {
                        HStack(alignment: .top) {
                            Text("API 地址")
                            Spacer()
                            Text(profile.baseURL)
                                .foregroundStyle(.secondary)
                                .multilineTextAlignment(.trailing)
                        }
                    }
                    HStack(alignment: .top) {
                        Text("API Key")
                        Spacer()
                        Text(profile.apiKey.isEmpty ? "未设置" : "••••••••" + profile.apiKey.suffix(4))
                            .foregroundStyle(.secondary)
                    }
                    HStack {
                        Text("模型")
                        Spacer()
                        Text(profile.model.isEmpty ? "未选模型" : profile.model)
                            .foregroundStyle(.secondary)
                    }
                }

                Section {
                    Button {
                        onActivate()
                        dismiss()
                    } label: {
                        Label(profile.isActive ? "正在使用（默认）" : "设为默认配置",
                              systemImage: profile.isActive ? "checkmark.circle.fill" : "star")
                            .foregroundStyle(profile.isActive ? .secondary : .blue)
                    }
                    .disabled(profile.isActive)

                    Button {
                        onEdit()
                        dismiss()
                    } label: {
                        Label("编辑此配置", systemImage: "pencil")
                    }
                }

                Section {
                    Button(role: .destructive) {
                        showDeleteConfirm = true
                    } label: {
                        Label("删除此配置", systemImage: "trash")
                    }
                }
            }
            .navigationTitle(profile.name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完成") { dismiss() }
                }
            }
            .confirmationDialog("删除「\(profile.name)」？", isPresented: $showDeleteConfirm, titleVisibility: .visible) {
                Button("删除", role: .destructive) {
                    onDelete()
                    dismiss()
                }
                Button("取消", role: .cancel) {}
            }
        }
    }
}

#Preview {
    AIAgentDetailView(
        profile: AIAgentProfile(name: "豆包", provider: .custom, model: "doubao-seed-1-6-flash-250828"),
        onEdit: {},
        onActivate: {},
        onDelete: {}
    )
}