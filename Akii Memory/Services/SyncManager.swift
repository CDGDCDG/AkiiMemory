//
//  SyncManager.swift
//  Akii Memory
//
//  Created by DoGGle Chen on 2/12/26.
//

import Foundation
import SwiftData
import SwiftUI
import Combine

class SyncManager: ObservableObject {
    static let shared = SyncManager()
    
    @Published var isSyncing = false
    @Published var lastSyncTime: Date? {
        didSet {
            AppConstants.sharedDefaults.set(lastSyncTime, forKey: AppConstants.Keys.lastSyncTime)
        }
    }
    
    private let serverURL = "https://dav.jianguoyun.com/dav/" // 坚果云默认地址
    
    private init() {
        if let time = AppConstants.sharedDefaults.object(forKey: AppConstants.Keys.lastSyncTime) as? Date {
            lastSyncTime = time
        }
    }
    
    // MARK: - 数据备份结构 (DTO)
    struct BackupData: Codable {
        struct ItemData: Codable {
            let id: UUID
            let type: String
            let title: String
            let content: String
            let date: Date
            let note: String
            let imageData: Data?
        }
        
        struct ExpenseData: Codable {
            let id: UUID
            let amount: Double
            let category: String
            let note: String
            let date: Date
            let type: String
            let content: String
            let imageData: Data?
        }
        
        struct JobData: Codable {
            let date: Date
            let content: String
            let duration: Double
            let payer: String
            let note: String
            let type: String
            let customIncome: Double?
            let isPaid: Bool
            let expenseID: UUID?
            let id: UUID
        }
        
        let items: [ItemData]
        let expenses: [ExpenseData]
        let jobs: [JobData]
        let version: Int = 2 // 升级版本号以区分旧版架构
        let backupDate: Date = Date()
    }
    
    // MARK: - 主同步方法
    func sync(context: ModelContext) async {
        guard let username = AppConstants.sharedDefaults.string(forKey: AppConstants.Keys.nutstoreUser), !username.isEmpty,
              let password = AppConstants.sharedDefaults.string(forKey: AppConstants.Keys.nutstorePass), !password.isEmpty else {
            print("⚠️ 未配置坚果云账号，跳过同步")
            return
        }
        
        await MainActor.run { isSyncing = true }
        defer { Task { @MainActor in isSyncing = false } }
        
        do {
            // 1. 准备本地数据
            let localData = try prepareLocalData(context: context)
            
            let encoder = JSONEncoder()
            encoder.dateEncodingStrategy = .iso8601
            let localJSON = try encoder.encode(localData)
            
            // 2. 上传到坚果云
            try await upload(data: localJSON, filename: "AkiiMemory_CloudBackup.json", username: username, password: password)
            
            await MainActor.run { lastSyncTime = Date() }
            print("✅ 坚果云同步成功")
            
        } catch {
            print("❌ 同步失败: \(error)")
        }
    }
    
    // MARK: - 内部处理方法
    private func prepareLocalData(context: ModelContext) throws -> BackupData {
        // 获取所有数据
        let items = try context.fetch(FetchDescriptor<RecognizedItem>())
        let expenses = try context.fetch(FetchDescriptor<Expense>())
        let jobs = try context.fetch(FetchDescriptor<PartTimeJob>())
        
        // 映射 Memo
        let itemData = items.map { item in
            BackupData.ItemData(
                id: item.id,
                type: item.type.rawValue,
                title: item.title,
                content: item.content,
                date: item.date,
                note: item.note,
                imageData: item.imageData
            )
        }
        
        // 映射记账 (适配新字段)
        let expenseData = expenses.map { expense in
            BackupData.ExpenseData(
                id: expense.id,
                amount: expense.amount,
                category: expense.category,
                note: expense.note,
                date: expense.date,
                type: expense.type.rawValue, // ✅ 修复：使用枚举的 rawValue
                content: expense.content,    // ✅ 新增字段同步
                imageData: expense.imageData // ✅ 新增字段同步
            )
        }
        
        // 映射兼职
        let jobData = jobs.map { job in
            BackupData.JobData(
                date: job.date,
                content: job.content,
                duration: job.duration,
                payer: job.payer,
                note: job.note,
                type: job.type.rawValue,
                customIncome: job.customIncome,
                isPaid: job.isPaid,
                expenseID: job.expenseID,
                id: job.id
            )
        }
        
        return BackupData(items: itemData, expenses: expenseData, jobs: jobData)
    }
    
    private func upload(data: Data, filename: String, username: String, password: String) async throws {
        // 坚果云 WebDAV 需要先确保路径存在，此处简化为直接 PUT
        let urlString = serverURL + filename
        
        guard let url = URL(string: urlString) else { throw URLError(.badURL) }
        
        var request = URLRequest(url: url)
        request.httpMethod = "PUT"
        
        // Basic Auth
        let loginString = "\(username):\(password)"
        guard let loginData = loginString.data(using: .utf8) else { throw URLError(.userAuthenticationRequired) }
        let base64LoginString = loginData.base64EncodedString()
        request.setValue("Basic \(base64LoginString)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        let (_, response) = try await URLSession.shared.upload(for: request, from: data)
        
        if let httpResponse = response as? HTTPURLResponse, !(200...299).contains(httpResponse.statusCode) {
            print("WebDAV Error Status Code: \(httpResponse.statusCode)")
            throw URLError(.badServerResponse)
        }
    }
}
