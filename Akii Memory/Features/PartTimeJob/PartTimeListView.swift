//
//  PartTimeListView.swift
//  Akii Memory
//
//  Created by DoGGle Chen on 2/12/26.
//

import SwiftUI
import SwiftData
import UniformTypeIdentifiers

struct PartTimeListView: View {
    @Environment(\.modelContext) private var modelContext
    // ✅ 自动监听数据库变化并实时刷新
    @Query(sort: \PartTimeJob.date, order: .reverse) private var jobs: [PartTimeJob]
    
    // 状态控制
    @State private var showAddSheet = false
    @State private var showFileImporter = false
    @State private var importMessage = ""
    @State private var showImportAlert = false
    @State private var selectedJob: PartTimeJob?
    @State private var filterStatus: FilterStatus = .all
    
    enum FilterStatus: String, CaseIterable, Identifiable {
        case all = "全部"
        case unpaid = "未结"
        case paid = "已结"
        var id: String { self.rawValue }
    }
    
    // MARK: - 数据计算逻辑
    
    var filteredJobs: [PartTimeJob] {
        switch filterStatus {
        case .all: return jobs
        case .unpaid: return jobs.filter { !$0.isPaid }
        case .paid: return jobs.filter { $0.isPaid }
        }
    }
    
    var totalPaid: Double {
        jobs.filter { $0.isPaid }.reduce(0) { $0 + $1.income }
    }
    
    var totalUnpaid: Double {
        jobs.filter { !$0.isPaid }.reduce(0) { $0 + $1.income }
    }
    
    var unpaidProjectNames: [String] {
        jobs.filter { !$0.isPaid }.map { $0.content }
    }
    
    var groupedJobs: [Date: [PartTimeJob]] {
        Dictionary(grouping: filteredJobs) { job in
            Calendar.current.date(from: Calendar.current.dateComponents([.year, .month], from: job.date)) ?? Date()
        }
    }
    
    var sortedMonths: [Date] {
        groupedJobs.keys.sorted(by: >)
    }

    // MARK: - 视图主体
    var body: some View {
        NavigationStack {
            List {
                // 1. 顶部统计区域
                Section {
                    VStack(spacing: 12) {
                        HStack(spacing: 12) {
                            StatBlock(title: "已结清", amount: totalPaid, color: .green, icon: "checkmark.seal.fill")
                            StatBlock(title: "待结算", amount: totalUnpaid, color: .orange, icon: "clock.badge.checkmark.fill")
                        }
                        
                        if !unpaidProjectNames.isEmpty {
                            UnpaidProjectsBlock(names: unpaidProjectNames)
                        }
                    }
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets(top: 10, leading: 0, bottom: 10, trailing: 0))
                }
                
                // 2. 筛选器
                Section {
                    Picker("筛选", selection: $filterStatus) {
                        ForEach(FilterStatus.allCases) { status in
                            Text(status.rawValue).tag(status)
                        }
                    }
                    .pickerStyle(.segmented)
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets(top: 0, leading: 0, bottom: 0, trailing: 0))
                    .padding(.bottom, 8)
                }
                
                // 3. 数据列表
                if filteredJobs.isEmpty {
                    ContentUnavailableView(
                        "暂无工作记录",
                        systemImage: "doc.text.magnifyingglass",
                        description: Text(filterStatus == .all ? "点击右上角 + 开始记录你的收入" : "在该筛选条件下没有找到记录")
                    )
                    .listRowBackground(Color.clear)
                } else {
                    ForEach(sortedMonths, id: \.self) { month in
                        Section {
                            ForEach(groupedJobs[month] ?? []) { job in
                                Button {
                                    selectedJob = job
                                } label: {
                                    JobRowView(job: job)
                                }
                                .buttonStyle(.plain)
                                .swipeActions(edge: .leading, allowsFullSwipe: true) {
                                    Button {
                                        withAnimation(.spring()) {
                                            job.isPaid.toggle()
                                            // 同步进账到记账板块
                                            JobSyncService.syncExpense(for: job, context: modelContext)
                                        }
                                    } label: {
                                        Label(job.isPaid ? "设为未结" : "确认结账",
                                              systemImage: job.isPaid ? "arrow.uturn.backward.circle" : "dollarsign.circle")
                                    }
                                    .tint(job.isPaid ? .gray : .green)
                                }
                                .swipeActions(edge: .trailing) {
                                    Button(role: .destructive) {
                                        modelContext.delete(job)
                                    } label: {
                                        Label("删除", systemImage: "trash")
                                    }
                                }
                            }
                        } header: {
                            monthHeader(month)
                        }
                    }
                }
            }
            .navigationTitle("工作统计")
            .toolbar {
                ToolbarItemGroup(placement: .primaryAction) {
                    Menu {
                        Button { showFileImporter = true } label: {
                            Label("从 CSV 导入", systemImage: "square.and.arrow.down")
                        }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                    }
                    
                    Button { showAddSheet = true } label: {
                        Image(systemName: "plus.circle.fill")
                            .font(.title3)
                    }
                }
            }
            // 详情表单页（复用你的 PartTimeDetailSheet）
            .sheet(item: $selectedJob) { job in
                PartTimeDetailSheet(job: job)
            }
            // 新增表单页
            .sheet(isPresented: $showAddSheet) {
                AddJobView()
            }
            .fileImporter(
                isPresented: $showFileImporter,
                allowedContentTypes: [.commaSeparatedText],
                allowsMultipleSelection: false
            ) { result in
                handleImport(result: result)
            }
            .alert("数据导入", isPresented: $showImportAlert) {
                Button("好", role: .cancel) { }
            } message: {
                Text(importMessage)
            }
        }
    }
    
    // MARK: - 辅助方法
    
    private func monthHeader(_ month: Date) -> some View {
        let monthJobs = groupedJobs[month] ?? []
        let income = monthJobs.reduce(0) { $0 + $1.income }
        return HStack {
            Text(month.formatted(.dateTime.year().month()))
                .font(.system(.subheadline, design: .rounded)).fontWeight(.bold)
            Spacer()
            Text("月累计: ¥\(String(format: "%.1f", income))")
                .font(.caption).foregroundStyle(.blue)
        }
        .padding(.vertical, 4)
    }

    private func handleImport(result: Result<[URL], Error>) {
            switch result {
            case .success(let urls):
                guard let url = urls.first else { return }
                
                // 必须请求安全访问权限（针对 iCloud 或外部文件）
                if url.startAccessingSecurityScopedResource() {
                    defer { url.stopAccessingSecurityScopedResource() }
                    
                    do {
                        // 1. 读取文件内容
                        let content = try String(contentsOf: url, encoding: .utf8)
                        
                        // 2. 调用 Service 执行真正的导入
                        let count = JobImportService.importFromCSV(content, context: modelContext)
                        
                        // 3. 补偿同步：确保所有已结款记录都同步进账
                        JobSyncService.reconcileAll(context: modelContext)
                        
                        // 4. 更新反馈信息
                        if count > 0 {
                            importMessage = "成功导入 \(count) 条记录 ✅（已同步进账）"
                        } else {
                            importMessage = "未发现有效数据，请检查 CSV 格式"
                        }
                        showImportAlert = true
                        
                    } catch {
                        importMessage = "读取文件失败: \(error.localizedDescription)"
                        showImportAlert = true
                    }
                }
            case .failure(let error):
                importMessage = "导入失败: \(error.localizedDescription)"
                showImportAlert = true
            }
        }
    
}

// MARK: - 子组件 (保持原有逻辑并美化)

struct StatBlock: View {
    let title: String
    let amount: Double
    let color: Color
    let icon: String
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: icon).font(.caption2)
                Text(title).font(.caption.weight(.bold))
            }
            .foregroundStyle(color)
            
            Text("¥\(String(format: "%.0f", amount))")
                .font(.system(size: 22, weight: .bold, design: .rounded))
                .foregroundStyle(.primary)
                .minimumScaleFactor(0.7)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(color.opacity(0.12))
        .cornerRadius(16)
    }
}
// MARK: - 辅助子组件

struct UnpaidProjectsBlock: View {
    let names: [String]
    @State private var isExpanded = false
    
    var displayNames: [String] {
        isExpanded ? names : Array(names.prefix(3))
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Image(systemName: "list.clipboard.fill").foregroundStyle(.orange)
                Text("待结项目").font(.caption.bold()).foregroundStyle(.secondary)
                Spacer()
                Text("\(names.count) 项").font(.caption2)
                    .padding(.horizontal, 6).padding(.vertical, 2)
                    .background(Color.orange.opacity(0.2)).cornerRadius(4)
                    .foregroundStyle(.orange)
            }
            
            VStack(alignment: .leading, spacing: 6) {
                ForEach(displayNames.indices, id: \.self) { index in
                    HStack(spacing: 6) {
                        Circle().fill(Color.orange).frame(width: 4, height: 4)
                        Text(displayNames[index]).font(.system(size: 13)).lineLimit(1)
                    }
                }
            }
            
            if names.count > 3 {
                Button {
                    withAnimation(.spring()) { isExpanded.toggle() }
                } label: {
                    HStack(spacing: 4) {
                        Text(isExpanded ? "收起" : "展开全部")
                        Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                    }
                    .font(.caption2).foregroundStyle(.orange)
                    .frame(maxWidth: .infinity).padding(.top, 4)
                }
            }
        }
        .padding()
        .background(Color(uiColor: .secondarySystemGroupedBackground))
        .cornerRadius(16)
    }
}

struct JobRowView: View {
    let job: PartTimeJob
    
    var body: some View {
        HStack(spacing: 12) {
            // 状态指示条
            RoundedRectangle(cornerRadius: 2)
                .fill(job.isPaid ? Color.green : Color.orange)
                .frame(width: 4)
                .padding(.vertical, 4)
            
            VStack(alignment: .leading, spacing: 4) {
                Text(job.content)
                    .font(.system(.body, design: .rounded))
                    .fontWeight(.semibold)
                
                HStack(spacing: 6) {
                    Text(job.date.formatted(.dateTime.day().month()))
                    if !job.payer.isEmpty {
                        Text("·")
                        Text(job.payer)
                    }
                }
                .font(.caption2)
                .foregroundStyle(.secondary)
            }
            
            Spacer()
            
            VStack(alignment: .trailing, spacing: 4) {
                Text("¥\(String(format: "%.1f", job.income))")
                    .font(.system(.body, design: .rounded))
                    .fontWeight(.bold)
                    .foregroundStyle(job.isPaid ? .green : .orange)
                
                if job.type == .workStudy {
                    Text("\(String(format: "%.1f", job.duration))h")
                        .font(.system(size: 10))
                        .padding(.horizontal, 4)
                        .background(Color.secondary.opacity(0.1))
                        .cornerRadius(3)
                }
            }
        }
        .padding(.vertical, 8)
        .contentShape(Rectangle()) // 确保整行可点击
    }
}
