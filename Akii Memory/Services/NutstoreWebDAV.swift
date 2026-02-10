//
//  NutstoreWebDAV.swift
//  Akii Memory
//
//  Created by DoGGle Chen on 2/11/26.
//


import Foundation

// MARK: - Nutstore WebDAV Service
// 专门处理与坚果云 (Jianguoyun) 服务器的通信

final class NutstoreWebDAV {
    
    // 坚果云 WebDAV 的官方根路径
    private let baseURL = URL(string: "https://dav.jianguoyun.com/dav/")!
    
    // MARK: - API
    
    /// 上传文件 (覆盖写入)
    /// - Parameters:
    ///   - data: 要上传的 JSON 二进制数据
    ///   - path: 文件名 (e.g. "akii_backup.json")
    ///   - username: 坚果云账号
    ///   - password: 应用专用密码 (不是登录密码)
    func upload(data: Data, path: String, username: String, password: String) async throws {
        
        // 1. 拼接完整 URL
        let fileURL = baseURL.appendingPathComponent(path)
        
        // 2. 构建请求
        var request = URLRequest(url: fileURL)
        request.httpMethod = "PUT" // WebDAV 上传标准方法
        
        // 3. 添加认证头
        addAuthHeader(to: &request, username: username, password: password)
        
        // 4. 设置内容
        request.httpBody = data
        
        // 5. 发送请求
        // WebDAV 成功通常返回 201 Created 或 204 No Content
        let (_, response) = try await URLSession.shared.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse,
              (200...299).contains(httpResponse.statusCode) else {
            throw WebDAVError.uploadFailed
        }
    }
    
    /// 下载文件
    /// - Returns: 文件内容的二进制数据
    func download(path: String, username: String, password: String) async throws -> Data {
        
        let fileURL = baseURL.appendingPathComponent(path)
        
        var request = URLRequest(url: fileURL)
        request.httpMethod = "GET"
        
        addAuthHeader(to: &request, username: username, password: password)
        
        let (data, response) = try await URLSession.shared.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse else {
            throw WebDAVError.networkError
        }
        
        // 如果文件不存在 (404)，抛出特定错误，方便上层处理
        if httpResponse.statusCode == 404 {
            throw WebDAVError.fileNotFound
        }
        
        guard (200...299).contains(httpResponse.statusCode) else {
            throw WebDAVError.downloadFailed
        }
        
        return data
    }
    
    // MARK: - Helper
    
    private func addAuthHeader(to request: inout URLRequest, username: String, password: String) {
        // Basic Auth 标准格式: "username:password" 进行 Base64 编码
        let loginString = "\(username):\(password)"
        guard let loginData = loginString.data(using: .utf8) else { return }
        let base64LoginString = loginData.base64EncodedString()
        
        request.setValue("Basic \(base64LoginString)", forHTTPHeaderField: "Authorization")
    }
}

// MARK: - Errors

enum WebDAVError: Error, LocalizedError {
    case uploadFailed
    case downloadFailed
    case fileNotFound
    case networkError
    
    var errorDescription: String? {
        switch self {
        case .uploadFailed: return "上传失败，请检查网络或密码权限"
        case .downloadFailed: return "下载失败，请稍后重试"
        case .fileNotFound: return "云端暂无备份文件"
        case .networkError: return "网络连接异常"
        }
    }
}
