//
//  ExpenseView.swift
//  Akii Memory
//
//  Created by DoGGle Chen on 2/11/26.
//

import SwiftUI
import SwiftData
import Charts

struct ExpenseView: View {
    @Environment(\.modelContext) private var modelContext
    // 获取所有账单
    @Query(sort: \Expense.date, order: .reverse) private var allExpenses: [Expense]
    
    @State private var selectedMonth = Date()
    @State private var showAddSheet = false
    
    private let chartColors: [Color] = [
        .blue, .orange, .green, .pink, .purple, .yellow, .cyan, .indigo, .mint, .teal, .brown, .red
    ]
    
    // MARK: - 逻辑部分
    private var monthlyExpenses: [Expense] {
        let calendar = Calendar.current
        return allExpenses.filter { expense in
            calendar.isDate(expense.date, equalTo: selectedMonth, toGranularity: .month)
        }
    }
    
    private var totalIncome: Double {
        monthlyExpenses.filter { $0.type == .income }.reduce(0) { $0 + $1.amount }
    }
    
    private var totalExpense: Double {
        monthlyExpenses.filter { $0.type == .expense }.reduce(0) { $0 + $1.amount }
    }
    
    private var expenseChartData: [(category: String, amount: Double)] {
        let grouped = Dictionary(grouping: monthlyExpenses.filter { $0.type == .expense }) { $0.category }
        return grouped.map { (key, values) in
            (category: key, amount: values.reduce(0) { $0 + $1.amount })
        }.sorted { $0.amount > $1.amount }
    }

    var body: some View {
        NavigationStack {
            // ✅ 改用 List 以支持滑动删除
            List {
                // MARK: - 1. 顶部仪表盘区域 (作为 List 的头部)
                Group {
                    VStack(spacing: 20) {
                        monthSwitcher
                        summaryCard

                        if !expenseChartData.isEmpty {
                            expenseDonutSection
                        } else {
                            ContentUnavailableView("本月无支出", systemImage: "tray")
                                .frame(height: 200)
                        }
                    }
                    .padding(.bottom, 10) // 底部留白
                }
                .listRowSeparator(.hidden)      // 隐藏分割线
                .listRowInsets(EdgeInsets())    // 移除默认边距，让卡片撑满
                .listRowBackground(Color.clear) // 背景透明
                
                // MARK: - 2. 账单列表区域 (支持删除)
                Section(header: Text("账单明细").font(.subheadline).foregroundStyle(.secondary)) {
                    ForEach(monthlyExpenses) { expense in
                        // 使用 ZStack 隐藏 NavigationLink 的默认小箭头，保持自定义卡片样式
                        ZStack {
                            NavigationLink(destination: ExpenseDetailView(expense: expense)) {
                                EmptyView()
                            }
                            .opacity(0) // 隐藏点击热区，但保留跳转功能
                            
                            // 自定义行视图
                            expenseRowView(expense: expense)
                        }
                        .listRowSeparator(.hidden)
                        .listRowBackground(Color.clear)
                        // 调整卡片间距：上下留白，左右缩进
                        .listRowInsets(EdgeInsets(top: 6, leading: 16, bottom: 6, trailing: 16))
                    }
                    // ✅ 核心：添加左滑删除
                    .onDelete(perform: deleteExpense)
                }
            }
            .listStyle(.plain) // 使用 Plain 样式以便自定义
            .navigationTitle("收支明细")
            .background(Color(.systemGroupedBackground)) // 列表背景色
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button { showAddSheet = true } label: {
                        Image(systemName: "plus.circle.fill").font(.title3)
                    }
                }
            }
            .sheet(isPresented: $showAddSheet) {
                AddExpenseView()
            }
        }
    }
    
    // MARK: - 删除逻辑
    private func deleteExpense(offsets: IndexSet) {
        withAnimation {
            offsets.map { monthlyExpenses[$0] }.forEach(modelContext.delete)
            // SwiftData 通常会自动保存，无需显式 save
        }
    }
    
    // MARK: - 子视图组件
    
    // 提取出来的行视图 (原 transactionListView 中的内容)
    private func expenseRowView(expense: Expense) -> some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 6) {
                // 1. 类型/分类
                Text(expense.category)
                    .font(.body)
                    .bold()
                    .foregroundStyle(.primary)
                
                // 2. 日期 + 备注
                HStack(spacing: 8) {
                    Text(expense.date, format: .dateTime.day().month())
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    
                    if !expense.note.isEmpty {
                        Text("| \(expense.note)")
                            .font(.caption)
                            .foregroundStyle(.secondary.opacity(0.8))
                            .lineLimit(1)
                    }
                }
            }
            
            Spacer()
            
            Text("\(expense.type == .income ? "+" : "-")¥\(expense.amount, specifier: "%.2f")")
                .font(.system(.body, design: .rounded)).bold()
                .foregroundStyle(expense.type == .income ? .green : .primary)
                .contentTransition(.numericText())
                .animation(.snappy(duration: 0.35), value: selectedMonth)
        }
        .padding()
        .background(Color(.secondarySystemGroupedBackground)) // 卡片背景
        .clipShape(RoundedRectangle(cornerRadius: 12))        // 卡片圆角
        .shadow(color: .black.opacity(0.05), radius: 2, x: 0, y: 1) // 轻微阴影
    }
    
    private var monthSwitcher: some View {
        HStack {
            Button(action: { changeMonth(by: -1) }) {
                Image(systemName: "chevron.left.circle.fill").font(.title2)
            }
            .buttonStyle(.plain) // 防止 List 点击穿透
            
            Text(selectedMonth, format: .dateTime.year().month())
                .font(.headline).frame(width: 120)
            
            Button(action: { changeMonth(by: 1) }) {
                Image(systemName: "chevron.right.circle.fill").font(.title2)
            }
            .buttonStyle(.plain)
        }
        .padding(.top, 10)
    }
    
    private var summaryCard: some View {
        HStack(spacing: 16) {
            summaryItem(title: "收入", amount: totalIncome, color: .green)
            summaryItem(title: "支出", amount: totalExpense, color: .red)
            summaryItem(title: "结余", amount: totalIncome - totalExpense, color: .primary)
        }
        .padding()
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .padding(.horizontal, 16) // List 中需要手动加水平边距
    }
    
    private var expenseDonutSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("支出占比").font(.subheadline).foregroundStyle(.secondary)
            
            HStack(spacing: 24) {
                // 左侧圆环
                Chart(Array(expenseChartData.enumerated()), id: \.element.category) { index, item in
                    SectorMark(
                        angle: .value("金额", item.amount),
                        innerRadius: .ratio(0.65),
                        angularInset: 1.5
                    )
                    .cornerRadius(5)
                    .foregroundStyle(chartColors[index % chartColors.count])
                }
                .frame(width: 140, height: 140)
                .chartLegend(.hidden)
                .overlay {
                    VStack {
                        Text("总支出").font(.caption2).foregroundStyle(.secondary)
                        Text("¥\(Int(totalExpense))")
                            .font(.system(size: 14, weight: .bold, design: .rounded))
                            .contentTransition(.numericText())
                    }
                }
                
                // 右侧分类清单
                VStack(alignment: .leading, spacing: 10) {
                    ForEach(Array(expenseChartData.prefix(6).enumerated()), id: \.element.category) { index, item in
                        HStack(spacing: 8) {
                            Circle()
                                .fill(chartColors[index % chartColors.count])
                                .frame(width: 8, height: 8)
                            
                            Text(item.category)
                                .font(.caption)
                                .lineLimit(1)
                            
                            Spacer()
                            
                            Text("¥\(Int(item.amount))")
                                .font(.caption.monospaced())
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
        }
        .padding(20)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .padding(.horizontal, 16) // List 中需要手动加水平边距
    }
    
    private func changeMonth(by value: Int) {
        withAnimation(.snappy(duration: 0.35)) {
            if let newDate = Calendar.current.date(byAdding: .month, value: value, to: selectedMonth) {
                selectedMonth = newDate
            }
        }
    }
    
    private func summaryItem(title: String, amount: Double, color: Color) -> some View {
        VStack {
            Text(title).font(.caption).foregroundStyle(.secondary)
            Text("¥\(Int(amount))")
                .font(.headline)
                .foregroundStyle(color)
                .lineLimit(1)
                .contentTransition(.numericText())
                .animation(.snappy(duration: 0.35), value: selectedMonth)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(title) \(Int(amount)) 元")
    }
}
